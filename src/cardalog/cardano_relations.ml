let ( let* ) result f = match result with Ok value -> f value | Error _ as error -> error

type relation_kind =
  | Tx_signatory
  | Tx_validity_lower
  (* T-L (gap-closure 2026-10-03): the validity-interval UPPER bound. The
     readable finite value is the [tx_validity_end] table; the strict
     upper-bound fence is the computed [tx_validity_strict_before]
     relation. *)
  | Tx_validity_end
  | Tx_validity_strict_before
  | Tx_output
  | Tx_redeemer_int
  | Tx_output_value
  | Tx_output_lovelace
  | Tx_input_value
  | Tx_mint
  | Sum_output_asset
  | Sum_input_asset
  (* I-L (gap-closure 2026-10-03): own-script identity + credential
     equality. The running validator's own V3 script credential payload and
     the script-party (script_hash-keyed) mirrors of the pubkey-keyed value
     probes. *)
  | Own_script_hash
  | Tx_output_at_script
  | Tx_output_lovelace_at_script
  | Tx_output_value_at_script
  | Tx_input_value_at_script
  | Sum_output_asset_at_script
  | Sum_input_asset_at_script
  | Tx_output_datum
  | Tx_output_datum_integer
  | Tx_output_datum_bytes
  (* XR (gap-closure 2026-10-03): the rewarding purpose boundary. The
     REWARDING purpose head reads the stake credential the reward is paid
     to (identity-from-context only, FAM-2); the withdrawals probes read
     the transaction's withdrawals view (the claimed lovelace, presence,
     and the transaction-level count). *)
  | Reward_pubkey_credential
  | Reward_script_credential
  | Tx_pubkey_withdrawal
  | Tx_script_withdrawal
  | Withdrawal_count
  (* ML (residual-closure R3 2026-10-08): the minting purpose boundary. The
     MINTING purpose head reads the PolicyId the MintingScript carries
     (identity-from-context only, FAM-2); the keyed mint view enumerates the
     assets minted under a ground policy (names and quantities); the count
     view is the transaction-level minted-asset count. *)
  | Mint_policy_id
  | Tx_mint_asset
  | Mint_asset_count
  | Mint_policy_asset_count
  (* XL (residual-closure R3 wave 2, 2026-10-08): the certifying, voting,
     and proposing purpose boundaries. The CERTIFYING purpose head reads the
     TxCert the CertifyingScript carries (which certificate kind, and its
     credential payload — identity-from-context only, FAM-2); the VOTING
     purpose head reads the Voter (which role voted, and its key payload);
     the PROPOSING purpose head reads the ProposalProcedure (which
     governance action, and the deposit). Every view is semidet Out: at most
     one certificate / voter / proposal per ScriptInfo, and an absent
     fixture materializes zero rows — fail-closed, never a fabricated
     identity. *)
  | Cert_kind
  | Cert_pubkey_credential
  | Cert_script_credential
  | Voter_role
  | Voter_pubkey_credential
  | Voter_script_credential
  | Proposal_action
  | Proposal_deposit

let relation_name = function
  | Tx_signatory -> "tx_signatory"
  | Tx_validity_lower -> "tx_validity_lower"
  | Tx_validity_end -> "tx_validity_end"
  | Tx_validity_strict_before -> "tx_validity_strict_before"
  | Tx_output -> "tx_output"
  | Tx_redeemer_int -> "tx_redeemer_int"
  | Tx_output_value -> "tx_output_value"
  | Tx_output_lovelace -> "tx_output_lovelace"
  | Tx_input_value -> "tx_input_value"
  | Tx_mint -> "tx_mint"
  | Sum_output_asset -> "sum_output_asset"
  | Sum_input_asset -> "sum_input_asset"
  | Own_script_hash -> "own_script_hash"
  | Tx_output_at_script -> "tx_output_at_script"
  | Tx_output_lovelace_at_script -> "tx_output_lovelace_at_script"
  | Tx_output_value_at_script -> "tx_output_value_at_script"
  | Tx_input_value_at_script -> "tx_input_value_at_script"
  | Sum_output_asset_at_script -> "sum_output_asset_at_script"
  | Sum_input_asset_at_script -> "sum_input_asset_at_script"
  | Tx_output_datum -> "tx_output_datum"
  | Tx_output_datum_integer -> "tx_output_datum_integer"
  | Tx_output_datum_bytes -> "tx_output_datum_bytes"
  | Reward_pubkey_credential -> "reward_pubkey_credential"
  | Reward_script_credential -> "reward_script_credential"
  | Tx_pubkey_withdrawal -> "tx_pubkey_withdrawal"
  | Tx_script_withdrawal -> "tx_script_withdrawal"
  | Withdrawal_count -> "withdrawal_count"
  | Mint_policy_id -> "mint_policy_id"
  | Tx_mint_asset -> "tx_mint_asset"
  | Mint_asset_count -> "mint_asset_count"
  | Mint_policy_asset_count -> "mint_policy_asset_count"
  | Cert_kind -> "cert_kind"
  | Cert_pubkey_credential -> "cert_pubkey_credential"
  | Cert_script_credential -> "cert_script_credential"
  | Voter_role -> "voter_role"
  | Voter_pubkey_credential -> "voter_pubkey_credential"
  | Voter_script_credential -> "voter_script_credential"
  | Proposal_action -> "proposal_action"
  | Proposal_deposit -> "proposal_deposit"

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

type reserved_declaration = {
  kind : relation_kind;
  declaration : Checked.declaration;
}

type external_origin = {
  relation : relation_kind;
  fixture_index : Z.t;
  opaque_value : Cabol_kernel.Types.Pub_key_hash.t;
}

type external_row = {
  id : string;
  value : Fact_catalog.value;
  origin : external_origin;
}

type external_duplicate = {
  origin : external_origin;
  retained_row_id : string;
}

type external_relation = {
  kind : relation_kind;
  finite_bound : Z.t;
  source_occurrence_count : Z.t;
  admitted_count : Z.t;
  rows : external_row list;
  duplicates : external_duplicate list;
}

type typed_external_origin = {
  relation : relation_kind;
  fixture_index : Z.t;
  fixture_values : Fact_catalog.tuple;
}

type typed_external_row = {
  id : string;
  values : Fact_catalog.tuple;
  origin : typed_external_origin;
}

type typed_external_duplicate = {
  origin : typed_external_origin;
  retained_row_id : string;
}

type typed_external_relation = {
  kind : relation_kind;
  finite_bound : Z.t;
  source_occurrence_count : Z.t;
  admitted_count : Z.t;
  rows : typed_external_row list;
  duplicates : typed_external_duplicate list;
}

type external_table =
  | Signatory_table of external_relation
  | Typed_table of typed_external_relation

type semantic_status = Supported | Deferred

type limitations = {
  tx_signatory_fixture_row_identity : semantic_status;
  tx_validity_lower_fixture_row_identity : semantic_status;
  (* T-L (gap-closure 2026-10-03): the finite upper-bound view materializes
     its 0-or-1-row fixture table with the same typed Set semantics as the
     lower bound (no finite upper bound in the fixture ⇒ exactly zero rows,
     never a sentinel value). *)
  validity_end_fixture_row_identity : semantic_status;
  (* T-L: the strict upper-bound fence is computed at call time from the
     captured interval bound: finite [u] holds exactly for ground bound
     [t] with [u < t]; an infinite (absent) upper bound is FALSE for every
     bound — fail-closed, never wall-clock, never a sentinel. *)
  validity_strict_before_fence_semantics : semantic_status;
  tx_output_fixture_row_identity : semantic_status;
  tx_redeemer_int_fixture_row_identity : semantic_status;
  (* V-L (gap-closure 2026-10-03): the enumerated value relations
     (tx_output_value, tx_output_lovelace, tx_input_value, tx_mint)
     materialize fixture rows with the same typed Set semantics as
     tx_output — duplicate identical tuples collapse with provenance. *)
  enumerated_value_fixture_row_identity : semantic_status;
  (* V-L: sum_output_asset / sum_input_asset are computed det relations:
     the reference executor derives exactly one solution per ground key by
     summing the corresponding enumeration table, with absent assets
     totaling zero. Supported records that this computed semantics is
     totaling zero. The status records that this computed semantics is
     implemented and validated, not fixture-materialized. *)
  summed_asset_computed_semantics : semantic_status;
  (* I-L (gap-closure 2026-10-03): own_script_hash materializes exactly one
     context-derived row (the running validator's own V3 script credential
     payload) with the typed Set fixture semantics; no literal or label hash
     can fabricate it. *)
  own_script_hash_fixture_row_identity : semantic_status;
  (* I-L: the at-script value relations materialize script-party rows whose
     script_hash column is canonicalized to the decoded 28-byte payload, so
     a quoted typed constant (datum-declared credential) joins bytewise. *)
  script_party_enumerated_fixture_row_identity : semantic_status;
  (* D-L (gap-closure 2026-10-03): the output-datum relations read the raw
     Constr datum a tx output carries. tx_output_datum materializes one
     (party, tag) row per datum fixture row; tx_output_datum_integer and
     tx_output_datum_bytes materialize one row per typed field. A read that
     demands a datum shape the output does not carry (missing datum, wrong
     tag, out-of-arity index, wrong field type) has no row, so the goal
     fails and the policy fails closed at the read. *)
  output_datum_fixture_row_identity : semantic_status;
  (* XR (gap-closure 2026-10-03): the rewarding purpose head reads the
     REWARDING ScriptInfo's stake credential from the context fixture only
     (one typed Set row for the credential's kind, zero rows for the other
     kind or a non-rewarding context — fail-closed, never a fabricated
     identity); the withdrawals views materialize the transaction's
     withdrawals rows keyed by the decoded stake credential payload; the
     count view materializes exactly one row for a supplied withdrawals
     fixture and zero rows when the fixture is absent (no default count). *)
  rewarding_boundary_fixture_row_identity : semantic_status;
  (* ML (residual-closure R3 2026-10-08): the minting purpose head reads the
     MINTING ScriptInfo's PolicyId from the context fixture only (one typed
     Set row for a minting context, zero rows for a non-minting or absent
     context — fail-closed, never a fabricated policy id); the keyed mint
     view materializes the transaction's mint rows under a ground policy
     (the same mint map the V-L tx_mint enumeration reads); the count view
     materializes exactly one row for a supplied mint fixture (the distinct
     (currency symbol, token name) map size) and zero rows when the fixture
     is absent — no default count. *)
  minting_boundary_fixture_row_identity : semantic_status;
  (* XL (residual-closure R3 wave 2, 2026-10-08): the certifying purpose
     head reads the CertifyingScript's TxCert from the context fixture only
     (the certificate's kind tag and its credential payload — one row per
     declared view for a certifying context carrying a matching payload
     kind, zero rows for the other kind or a non-certifying context —
     fail-closed, never a fabricated certificate). *)
  certifying_boundary_fixture_row_identity : semantic_status;
  (* XL: the voting purpose head reads the VotingScript's Voter from the
     context fixture only (the voter's role tag and its key payload — one
     row per declared view for a voting context carrying a matching payload
     kind, zero rows for the other kind or a non-voting context —
     fail-closed, never a fabricated voter). A stake-pool voter's payload is
     the bare pool key hash; it rides the pubkey payload domain because at
     the ScriptInfo data level that is the same 28-byte pubkey-domain
     bytestring a pubkey credential carries. *)
  voting_boundary_fixture_row_identity : semantic_status;
  (* XL: the proposing purpose head reads the ProposingScript's
     ProposalProcedure from the context fixture only (the governance
     action's constructor tag and the deposit — one row per declared view
     for a proposing context, zero rows for a non-proposing context —
     fail-closed, never a fabricated proposal). *)
  proposing_boundary_fixture_row_identity : semantic_status;
  (* L97 (user decision 2026-11-14, "every output counts"): the tx_output
     tables admit one row per fixture occurrence — ledger row identity
     includes the output index, so byte-identical outputs are distinct rows
     and a sum over them counts every output (declared multiplicity stays
     Set). The shared on-chain residual paid-value walk sums every output
     the same way — model and chain agree on duplicate UTxOs, and this
     field reports Supported. *)
  tx_output_residual_sum_multiplicity : semantic_status;
  duplicate_rule_derivation_analysis : semantic_status;
  script_context_data_decoding : semantic_status;
  rule_query_execution : semantic_status;
  residual_uplc_lowering : semantic_status;
  determinism_solution_validation : semantic_status;
}

type t = {
  checked_program : Checked.program;
  planner : Planner.t;
  configured_bounds : Planner.finite_bound list;
  reserved : reserved_declaration;
  reserved_relations : reserved_declaration list;
  signatories : external_relation;
  validity_lower : typed_external_relation;
  (* T-L: the interval's effective upper bound exactly as fixed by the
     fixture: [Some u] is the finite closed bound "valid through u";
     [None] is the infinite upper bound (and the absent-fixture case —
     both fail closed; the model never invents a default or reads a
     clock). *)
  validity_upper : Z.t option;
  validity_end : typed_external_relation;
  outputs : typed_external_relation;
  redeemer_int : typed_external_relation;
  output_assets : typed_external_relation;
  output_lovelace : typed_external_relation;
  input_assets : typed_external_relation;
  mint : typed_external_relation;
  (* I-L (gap-closure 2026-10-03): own-script identity + script-party
     value probes. [own_script_hash] carries the single context-derived
     credential row; the *_at_script tables enumerate the transaction's
     script-credentialed outputs/inputs keyed by the owning script's
     credential payload (bytewise, decoded). *)
  own_script_hash : typed_external_relation;
  outputs_at_script : typed_external_relation;
  output_lovelace_at_script : typed_external_relation;
  output_assets_at_script : typed_external_relation;
  input_assets_at_script : typed_external_relation;
  output_datums : typed_external_relation;
  output_datum_integers : typed_external_relation;
  output_datum_bytes : typed_external_relation;
  (* XR (gap-closure 2026-10-03): the rewarding purpose boundary. The two
     purpose-head views carry the REWARDING ScriptInfo's stake credential
     (one row for the credential's kind, zero rows otherwise); the
     withdrawals probes enumerate the keyed rows; the count view carries
     the transaction-level withdrawal count. *)
  reward_pubkey_credential : typed_external_relation;
  reward_script_credential : typed_external_relation;
  pubkey_withdrawals : typed_external_relation;
  script_withdrawals : typed_external_relation;
  withdrawal_count : typed_external_relation;
  (* ML (residual-closure R3 2026-10-08): the minting purpose boundary. The
     purpose head carries the MINTING ScriptInfo's PolicyId (one row for a
     minting context, zero rows otherwise); the keyed mint view enumerates
     the transaction's mint rows (the same mint map tx_mint reads); the
     count view carries the transaction-level minted-asset count. *)
  mint_policy_id : typed_external_relation;
  mint_assets : typed_external_relation;
  mint_asset_count : typed_external_relation;
  (* R4MV: the per-policy mint census — the number of distinct token names
     the mint map carries under the keyed policy (In currency_symbol, Out
     integer, semidet); an absent policy materializes zero rows. *)
  mint_policy_assets : typed_external_relation;
  (* XL (residual-closure R3 wave 2, 2026-10-08): the certifying, voting,
     and proposing purpose boundaries. Each purpose-head view carries at
     most one context-derived row (the certificate's kind / credential, the
     voter's role / key payload, the proposal's action / deposit); an
     absent fixture materializes zero rows — fail-closed. *)
  cert_kind : typed_external_relation;
  cert_pubkey_credential : typed_external_relation;
  cert_script_credential : typed_external_relation;
  voter_role : typed_external_relation;
  voter_pubkey_credential : typed_external_relation;
  voter_script_credential : typed_external_relation;
  proposal_action : typed_external_relation;
  proposal_deposit : typed_external_relation;
  limitations : limitations;
}

type reserved_registry = {
  signatory : reserved_declaration;
  validity_lower : reserved_declaration option;
  validity_end : reserved_declaration option;
  validity_strict_before : reserved_declaration option;
  output : reserved_declaration option;
  redeemer_int : reserved_declaration option;
  output_value : reserved_declaration option;
  output_lovelace : reserved_declaration option;
  input_value : reserved_declaration option;
  mint : reserved_declaration option;
  sum_output : reserved_declaration option;
  sum_input : reserved_declaration option;
  own_script_hash : reserved_declaration option;
  output_at_script : reserved_declaration option;
  output_lovelace_at_script : reserved_declaration option;
  output_value_at_script : reserved_declaration option;
  input_value_at_script : reserved_declaration option;
  sum_output_at_script : reserved_declaration option;
  sum_input_at_script : reserved_declaration option;
  output_datum : reserved_declaration option;
  output_datum_integer : reserved_declaration option;
  output_datum_bytes : reserved_declaration option;
  reward_pubkey_credential : reserved_declaration option;
  reward_script_credential : reserved_declaration option;
  pubkey_withdrawal : reserved_declaration option;
  script_withdrawal : reserved_declaration option;
  withdrawal_count : reserved_declaration option;
  mint_policy_id : reserved_declaration option;
  mint_asset : reserved_declaration option;
  mint_asset_count : reserved_declaration option;
  mint_policy_asset_count : reserved_declaration option;
  cert_kind : reserved_declaration option;
  cert_pubkey_credential : reserved_declaration option;
  cert_script_credential : reserved_declaration option;
  voter_role : reserved_declaration option;
  voter_pubkey_credential : reserved_declaration option;
  voter_script_credential : reserved_declaration option;
  proposal_action : reserved_declaration option;
  proposal_deposit : reserved_declaration option;
  all : reserved_declaration list;
}

let format_error error =
  Printf.sprintf "%s: %s: %s" error.code
    (Syntax.string_of_span error.span) error.message

let default_span =
  {
    Syntax.start_pos = { filename = "<cardano-relations>"; line = 1; column = 1 };
    end_pos = { filename = "<cardano-relations>"; line = 1; column = 1 };
  }

let error code span message = Error { code; span; message }

let declaration_span (program : Checked.program) =
  match program with
  | (statement : Checked.statement) :: _ -> statement.span
  | [] -> default_span

let reserved_kind name =
  if String.equal name "tx_signatory" then Some Tx_signatory
  else if String.equal name "tx_validity_lower" then Some Tx_validity_lower
  else if String.equal name "tx_validity_end" then Some Tx_validity_end
  else if String.equal name "tx_validity_strict_before" then
    Some Tx_validity_strict_before
  else if String.equal name "tx_output" then Some Tx_output
  else if String.equal name "tx_redeemer_int" then Some Tx_redeemer_int
  else if String.equal name "tx_output_value" then Some Tx_output_value
  else if String.equal name "tx_output_lovelace" then Some Tx_output_lovelace
  else if String.equal name "tx_input_value" then Some Tx_input_value
  else if String.equal name "tx_mint" then Some Tx_mint
  else if String.equal name "sum_output_asset" then Some Sum_output_asset
  else if String.equal name "sum_input_asset" then Some Sum_input_asset
  else if String.equal name "own_script_hash" then Some Own_script_hash
  else if String.equal name "tx_output_at_script" then Some Tx_output_at_script
  else if String.equal name "tx_output_lovelace_at_script" then
    Some Tx_output_lovelace_at_script
  else if String.equal name "tx_output_value_at_script" then
    Some Tx_output_value_at_script
  else if String.equal name "tx_input_value_at_script" then
    Some Tx_input_value_at_script
  else if String.equal name "sum_output_asset_at_script" then
    Some Sum_output_asset_at_script
  else if String.equal name "sum_input_asset_at_script" then
    Some Sum_input_asset_at_script
  else if String.equal name "tx_output_datum" then Some Tx_output_datum
  else if String.equal name "tx_output_datum_integer" then Some Tx_output_datum_integer
  else if String.equal name "tx_output_datum_bytes" then Some Tx_output_datum_bytes
  else if String.equal name "reward_pubkey_credential" then
    Some Reward_pubkey_credential
  else if String.equal name "reward_script_credential" then
    Some Reward_script_credential
  else if String.equal name "tx_pubkey_withdrawal" then Some Tx_pubkey_withdrawal
  else if String.equal name "tx_script_withdrawal" then Some Tx_script_withdrawal
  else if String.equal name "withdrawal_count" then Some Withdrawal_count
  else if String.equal name "mint_policy_id" then Some Mint_policy_id
  else if String.equal name "tx_mint_asset" then Some Tx_mint_asset
  else if String.equal name "mint_asset_count" then Some Mint_asset_count
  else if String.equal name "mint_policy_asset_count" then Some Mint_policy_asset_count
  else if String.equal name "cert_kind" then Some Cert_kind
  else if String.equal name "cert_pubkey_credential" then
    Some Cert_pubkey_credential
  else if String.equal name "cert_script_credential" then
    Some Cert_script_credential
  else if String.equal name "voter_role" then Some Voter_role
  else if String.equal name "voter_pubkey_credential" then
    Some Voter_pubkey_credential
  else if String.equal name "voter_script_credential" then
    Some Voter_script_credential
  else if String.equal name "proposal_action" then Some Proposal_action
  else if String.equal name "proposal_deposit" then Some Proposal_deposit
  else None

let find_declarations program =
  List.filter_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Predicate declaration -> Some declaration
      | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
    program

(* T-L (gap-closure 2026-10-03, round-2 review F2): the names of this
   program's computed relations — the classification the reference runtime
   re-derives per declaration. Computed rows derive at call time and are
   never materialized, so a negated ground call would inspect an
   always-empty table and succeed vacuously; the planner refuses negation
   over them at scheduling (fail-closed), extending its "negative goal has
   an out argument" refusal. The summed-asset relations carry an
   `integer::out` total, so their negation is already refused by the
   out-argument law; the strict fence is the all-In computed relation. *)
let computed_relation_names (program : Checked.program) : string list =
  let declarations = find_declarations program in
  let reserved_declared name =
    List.exists
      (fun (declaration : Checked.declaration) ->
        String.equal declaration.Checked.name name)
      declarations
  in
  List.filter_map
    (fun (declaration : Checked.declaration) ->
      let name = declaration.Checked.name in
      let computed =
        if String.equal name "tx_validity_strict_before" then true
        else if String.equal name "sum_output_asset" then
          reserved_declared "tx_output_value"
        else if String.equal name "sum_input_asset" then
          reserved_declared "tx_input_value"
        else false
      in
      if computed then Some name else None)
    declarations

let syntax_type_equal checked source =
  match (checked, source) with
  | Checked.Integer, Syntax.Integer -> true
  | Checked.String, Syntax.String -> true
  | Checked.Named checked, Syntax.Named source -> String.equal checked source
  | Checked.Integer, (Syntax.String | Syntax.Named _)
  | Checked.String, (Syntax.Integer | Syntax.Named _)
  | Checked.Named _, (Syntax.Integer | Syntax.String) -> false

let syntax_mode_equal checked source =
  match (checked, source) with
  | Checked.In, Syntax.In | Checked.Out, Syntax.Out -> true
  | Checked.In, Syntax.Out | Checked.Out, Syntax.In -> false

let syntax_determinism_equal checked source =
  match (checked, source) with
  | Checked.Det, Syntax.Det
  | Checked.Semidet, Syntax.Semidet
  | Checked.Multi, Syntax.Multi
  | Checked.Nondet, Syntax.Nondet -> true
  | Checked.Det, (Syntax.Semidet | Syntax.Multi | Syntax.Nondet)
  | Checked.Semidet, (Syntax.Det | Syntax.Multi | Syntax.Nondet)
  | Checked.Multi, (Syntax.Det | Syntax.Semidet | Syntax.Nondet)
  | Checked.Nondet, (Syntax.Det | Syntax.Semidet | Syntax.Multi) -> false

let syntax_multiplicity_equal checked source =
  match (checked, source) with
  | Checked.Set, None -> true
  | Checked.Bag, Some { Syntax.node = Syntax.Bag; _ } -> true
  | Checked.Set, Some _ | Checked.Bag, None -> false

let registry_consistency_error span message =
  Some (error "CLOG-E2509" span message)

let validate_source_consistency kind (declaration : Checked.declaration) =
  let source_decl : Syntax.predicate_decl = declaration.source in
  let expected_name = relation_name kind in
  if not (String.equal declaration.name source_decl.name.node)
     || not (String.equal source_decl.name.node expected_name)
  then
    registry_consistency_error source_decl.name.span
      "checked reserved declaration name does not match source declaration"
  else if List.length declaration.arguments <> List.length source_decl.arguments then
    registry_consistency_error source_decl.name.span
      "checked reserved declaration arity does not match source declaration"
  else
    let rec check_arguments
        (checked : Checked.declaration_argument list)
        (source : Syntax.argument Syntax.located list) =
      match (checked, source) with
      | [], [] -> None
      | argument :: checked_rest, source_argument :: source_rest ->
          if not (syntax_type_equal argument.typ argument.source.typ.node) then
            registry_consistency_error argument.source.typ.span
              "checked reserved argument type does not match its source metadata"
          else if not (syntax_mode_equal argument.mode argument.source.mode.node) then
            registry_consistency_error argument.source.mode.span
              "checked reserved argument mode does not match its source metadata"
          else if not (syntax_type_equal argument.typ source_argument.node.typ.node) then
            registry_consistency_error source_argument.node.typ.span
              "checked reserved declaration type does not match source declaration"
          else if not (syntax_mode_equal argument.mode source_argument.node.mode.node) then
            registry_consistency_error source_argument.node.mode.span
              "checked reserved declaration mode does not match source declaration"
          else check_arguments checked_rest source_rest
      | _ ->
          registry_consistency_error source_decl.name.span
            "checked reserved declaration arguments are internally inconsistent"
    in
    match check_arguments declaration.arguments source_decl.arguments with
    | Some consistency_error -> Some consistency_error
    | None when
        not (syntax_determinism_equal declaration.determinism
               source_decl.determinism.node) ->
        registry_consistency_error source_decl.determinism.span
          "checked reserved declaration determinism does not match source declaration"
    | None when
        not (syntax_multiplicity_equal declaration.multiplicity
               source_decl.multiplicity) ->
        let span =
          match source_decl.multiplicity with
          | Some multiplicity -> multiplicity.span
          | None -> source_decl.name.span
        in
        registry_consistency_error span
          "checked reserved declaration multiplicity does not match source declaration"
    | None -> None

let expected_signature = function
  | Tx_signatory ->
      [ (Checked.Named "payment_key_hash", Checked.Out) ]
  | Tx_validity_lower -> [ (Checked.Integer, Checked.Out) ]
  (* T-L: the finite-case upper bound is readable (Out); the strict fence
     consumes a ground datum/literal bound (In) — the datum deadline joins
     at the fence goal, never inside it. *)
  | Tx_validity_end -> [ (Checked.Integer, Checked.Out) ]
  | Tx_validity_strict_before -> [ (Checked.Integer, Checked.In) ]
  | Tx_output ->
      [ (Checked.Named "payment_key_hash", Checked.Out);
        (Checked.Integer, Checked.Out) ]
  | Tx_redeemer_int -> [ (Checked.Integer, Checked.Out) ]
  | Tx_output_value ->
      [ (Checked.Named "payment_key_hash", Checked.Out);
        (Checked.Named "currency_symbol", Checked.Out);
        (Checked.Named "token_name", Checked.Out);
        (Checked.Integer, Checked.Out) ]
  | Tx_output_lovelace ->
      [ (Checked.Named "payment_key_hash", Checked.Out);
        (Checked.Integer, Checked.Out) ]
  | Tx_input_value ->
      [ (Checked.Named "payment_key_hash", Checked.Out);
        (Checked.Named "currency_symbol", Checked.Out);
        (Checked.Named "token_name", Checked.Out);
        (Checked.Integer, Checked.Out) ]
  | Tx_mint ->
      [ (Checked.Named "currency_symbol", Checked.Out);
        (Checked.Named "token_name", Checked.Out);
        (Checked.Integer, Checked.Out) ]
  | Sum_output_asset ->
      [ (Checked.Named "payment_key_hash", Checked.In);
        (Checked.Named "currency_symbol", Checked.In);
        (Checked.Named "token_name", Checked.In);
        (Checked.Integer, Checked.Out) ]
  | Sum_input_asset ->
      [ (Checked.Named "payment_key_hash", Checked.In);
        (Checked.Named "currency_symbol", Checked.In);
        (Checked.Named "token_name", Checked.In);
        (Checked.Integer, Checked.Out) ]
  (* I-L: the own-script identity relations. [own_script_hash] reads the
     running validator's own V3 script credential payload; the at-script
     probes key the script column `in` so the context-derived credential
     (bound by [own_script_hash]) or a datum-declared quoted constant
     selects rows bytewise — the checked surface's credential-equality join
     (an Out column would demand a fresh variable, CLOG-E2009). *)
  | Own_script_hash -> [ (Checked.Named "script_hash", Checked.Out) ]
  | Tx_output_at_script ->
      [ (Checked.Named "script_hash", Checked.In);
        (Checked.Integer, Checked.Out) ]
  | Tx_output_lovelace_at_script ->
      [ (Checked.Named "script_hash", Checked.In);
        (Checked.Integer, Checked.Out) ]
  | Tx_output_value_at_script ->
      [ (Checked.Named "script_hash", Checked.In);
        (Checked.Named "currency_symbol", Checked.Out);
        (Checked.Named "token_name", Checked.Out);
        (Checked.Integer, Checked.Out) ]
  | Tx_input_value_at_script ->
      [ (Checked.Named "script_hash", Checked.In);
        (Checked.Named "currency_symbol", Checked.Out);
        (Checked.Named "token_name", Checked.Out);
        (Checked.Integer, Checked.Out) ]
  | Sum_output_asset_at_script ->
      [ (Checked.Named "script_hash", Checked.In);
        (Checked.Named "currency_symbol", Checked.In);
        (Checked.Named "token_name", Checked.In);
        (Checked.Integer, Checked.Out) ]
  | Sum_input_asset_at_script ->
      [ (Checked.Named "script_hash", Checked.In);
        (Checked.Named "currency_symbol", Checked.In);
        (Checked.Named "token_name", Checked.In);
        (Checked.Integer, Checked.Out) ]
  (* D-L (gap-closure 2026-10-03): raw Constr reads of a tx output's datum.
     tx_output_datum enumerates (party, constructor tag); the field reads
     take the ground (party, tag, field index) key and yield the typed
     field value — the inline declared field type is the relation's own
     spelling (integer / string bytes), the stand-in until the shared
     datum-schema library resolves datum modules by name. *)
  | Tx_output_datum ->
      [ (Checked.Named "payment_key_hash", Checked.Out);
        (Checked.Integer, Checked.Out) ]
  | Tx_output_datum_integer ->
      [ (Checked.Named "payment_key_hash", Checked.In);
        (Checked.Integer, Checked.In);
        (Checked.Integer, Checked.In);
        (Checked.Integer, Checked.Out) ]
  | Tx_output_datum_bytes ->
      [ (Checked.Named "payment_key_hash", Checked.In);
        (Checked.Integer, Checked.In);
        (Checked.Integer, Checked.In);
        (Checked.String, Checked.Out) ]
  (* XR (gap-closure 2026-10-03): the rewarding purpose head. The two views
     read the stake credential the REWARDING ScriptInfo carries — a V3
     stake credential is a pubkey credential or a script credential, so
     each kind has its own typed semidet view; the wrong-kind case has no
     row and the policy fails closed (never a fabricated identity). The
     withdrawals probes key the stake credential `in` (the same law as the
     I-L at-script probes: an Out column would demand a fresh variable and
     could not state the reward join); the count view is the det
     transaction-level probe. *)
  | Reward_pubkey_credential ->
      [ (Checked.Named "payment_key_hash", Checked.Out) ]
  | Reward_script_credential -> [ (Checked.Named "script_hash", Checked.Out) ]
  | Tx_pubkey_withdrawal ->
      [ (Checked.Named "payment_key_hash", Checked.In);
        (Checked.Integer, Checked.Out) ]
  | Tx_script_withdrawal ->
      [ (Checked.Named "script_hash", Checked.In);
        (Checked.Integer, Checked.Out) ]
  | Withdrawal_count -> [ (Checked.Integer, Checked.Out) ]
  (* ML (residual-closure R3 2026-10-08): the minting purpose boundary. The
     purpose head reads the MINTING ScriptInfo's PolicyId (a currency
     symbol nominal, Out — identity from the context fixture only). The
     keyed mint view keys the policy column `in` (the same law as the XR
     withdrawals probes and the I-L at-script probes: an Out column would
     demand a fresh variable and could not state the policy join) and
     yields the minted asset's name and quantity (a negative quantity is a
     burn); a mint map may carry many token names under one policy, so the
     view is nondet. The count view is the transaction-level minted-asset
     count. *)
  | Mint_policy_id -> [ (Checked.Named "currency_symbol", Checked.Out) ]
  | Tx_mint_asset ->
      [ (Checked.Named "currency_symbol", Checked.In);
        (Checked.Named "token_name", Checked.Out);
        (Checked.Integer, Checked.Out) ]
  | Mint_asset_count -> [ (Checked.Integer, Checked.Out) ]
  (* R4MV: the per-policy mint census keys the policy column `in` (the
     keyed-view law) and counts the policy's distinct token names. *)
  | Mint_policy_asset_count ->
      [ (Checked.Named "currency_symbol", Checked.In);
        (Checked.Integer, Checked.Out) ]
  (* XL (residual-closure R3 wave 2, 2026-10-08): the certifying, voting,
     and proposing purpose heads. Every view is a single Out column — the
     certificate's kind tag or its credential payload, the voter's role tag
     or its key payload, the proposal's action tag or deposit. A TxCert /
     Voter / ProposalProcedure carries exactly one credential payload, so
     the pubkey and script views are the XR kind-split (the wrong-kind case
     has no row and the policy fails closed); the kind/role/action/deposit
     tags and the deposit are integers. *)
  | Cert_kind -> [ (Checked.Integer, Checked.Out) ]
  | Cert_pubkey_credential ->
      [ (Checked.Named "payment_key_hash", Checked.Out) ]
  | Cert_script_credential -> [ (Checked.Named "script_hash", Checked.Out) ]
  | Voter_role -> [ (Checked.Integer, Checked.Out) ]
  | Voter_pubkey_credential ->
      [ (Checked.Named "payment_key_hash", Checked.Out) ]
  | Voter_script_credential -> [ (Checked.Named "script_hash", Checked.Out) ]
  | Proposal_action -> [ (Checked.Integer, Checked.Out) ]
  | Proposal_deposit -> [ (Checked.Integer, Checked.Out) ]

let expected_determinism = function
  | Tx_validity_lower | Tx_redeemer_int | Own_script_hash -> Checked.Semidet
  | Tx_validity_end | Tx_validity_strict_before -> Checked.Semidet
  | Tx_signatory | Tx_output
  | Tx_output_value | Tx_output_lovelace | Tx_input_value | Tx_mint
  | Tx_output_at_script | Tx_output_lovelace_at_script
  | Tx_output_value_at_script | Tx_input_value_at_script ->
      Checked.Nondet
  | Sum_output_asset | Sum_input_asset
  | Sum_output_asset_at_script | Sum_input_asset_at_script ->
      Checked.Det
  | Tx_output_datum -> Checked.Nondet
  | Tx_output_datum_integer | Tx_output_datum_bytes -> Checked.Semidet
  (* XR: the purpose head views, the keyed withdrawals probes, and the
     count view hold at most one row per context (one stake credential per
     REWARDING ScriptInfo; the withdrawals map keys each credential at most
     once). An absent fixture materializes zero rows for every view — the
     policy fails closed, never a default credential, amount, or count. *)
  | Reward_pubkey_credential | Reward_script_credential -> Checked.Semidet
  | Tx_pubkey_withdrawal | Tx_script_withdrawal -> Checked.Semidet
  | Withdrawal_count -> Checked.Semidet
  (* ML: the purpose head and the count view hold at most one row per
     context (one PolicyId per MINTING ScriptInfo; the mint map keys each
     (currency symbol, token name) asset at most once, so the count is the
     map size). An absent fixture materializes zero rows for every view —
     the policy fails closed, never a default policy id, asset, or count.
     The keyed mint view is nondet: a mint map may carry many token names
     under one policy. *)
  | Mint_policy_id | Mint_asset_count | Mint_policy_asset_count ->
      Checked.Semidet
  | Tx_mint_asset -> Checked.Nondet
  (* XL: every certifying/voting/proposing view holds at most one row per
     context (one TxCert per CertifyingScript, one Voter per VotingScript,
     one ProposalProcedure per ProposingScript). An absent fixture
     materializes zero rows for every view — the policy fails closed,
     never a default certificate, voter, or proposal. *)
  | Cert_kind | Cert_pubkey_credential | Cert_script_credential
  | Voter_role | Voter_pubkey_credential | Voter_script_credential
  | Proposal_action | Proposal_deposit ->
      Checked.Semidet

let validation_codes = function
  | Tx_signatory -> ("CLOG-E2503", "CLOG-E2504", "CLOG-E2505", "CLOG-E2506", "CLOG-E2507")
  | Tx_validity_lower -> ("CLOG-E2520", "CLOG-E2521", "CLOG-E2522", "CLOG-E2523", "CLOG-E2524")
  | Tx_validity_end ->
      ("CLOG-E2943", "CLOG-E2944", "CLOG-E2945", "CLOG-E2946", "CLOG-E2947")
  | Tx_validity_strict_before ->
      ("CLOG-E2949", "CLOG-E2950", "CLOG-E2951", "CLOG-E2952", "CLOG-E2600")
  | Tx_output -> ("CLOG-E2530", "CLOG-E2531", "CLOG-E2532", "CLOG-E2533", "CLOG-E2534")
  | Tx_redeemer_int -> ("CLOG-E2540", "CLOG-E2541", "CLOG-E2542", "CLOG-E2543", "CLOG-E2544")
  | Tx_output_value -> ("CLOG-E2550", "CLOG-E2551", "CLOG-E2552", "CLOG-E2553", "CLOG-E2554")
  | Tx_output_lovelace ->
      ("CLOG-E2556", "CLOG-E2557", "CLOG-E2558", "CLOG-E2559", "CLOG-E2560")
  | Tx_input_value -> ("CLOG-E2562", "CLOG-E2563", "CLOG-E2564", "CLOG-E2565", "CLOG-E2566")
  | Tx_mint -> ("CLOG-E2568", "CLOG-E2569", "CLOG-E2570", "CLOG-E2571", "CLOG-E2572")
  | Sum_output_asset -> ("CLOG-E2574", "CLOG-E2575", "CLOG-E2576", "CLOG-E2577", "CLOG-E2578")
  | Sum_input_asset -> ("CLOG-E2580", "CLOG-E2581", "CLOG-E2582", "CLOG-E2583", "CLOG-E2584")
  | Own_script_hash ->
      ("CLOG-E2590", "CLOG-E2591", "CLOG-E2592", "CLOG-E2593", "CLOG-E2594")
  | Tx_output_at_script ->
      ("CLOG-E2620", "CLOG-E2621", "CLOG-E2622", "CLOG-E2623", "CLOG-E2624")
  | Tx_output_lovelace_at_script ->
      ("CLOG-E2626", "CLOG-E2627", "CLOG-E2628", "CLOG-E2629", "CLOG-E2630")
  | Tx_output_value_at_script ->
      ("CLOG-E2632", "CLOG-E2633", "CLOG-E2634", "CLOG-E2635", "CLOG-E2636")
  | Tx_input_value_at_script ->
      ("CLOG-E2638", "CLOG-E2639", "CLOG-E2640", "CLOG-E2641", "CLOG-E2642")
  | Sum_output_asset_at_script ->
      ("CLOG-E2644", "CLOG-E2645", "CLOG-E2646", "CLOG-E2647", "CLOG-E2648")
  | Sum_input_asset_at_script ->
      ("CLOG-E2651", "CLOG-E2652", "CLOG-E2653", "CLOG-E2654", "CLOG-E2655")
  | Tx_output_datum -> ("CLOG-E2954", "CLOG-E2955", "CLOG-E2956", "CLOG-E2957", "CLOG-E2958")
  | Tx_output_datum_integer ->
      ("CLOG-E2959", "CLOG-E2960", "CLOG-E2597", "CLOG-E2598", "CLOG-E2599")
  | Tx_output_datum_bytes ->
      ("CLOG-E2927", "CLOG-E2928", "CLOG-E2929", "CLOG-E2930", "CLOG-E2931")
  (* XR (gap-closure 2026-10-03): the rewarding purpose boundary. Five-code
     signature blocks (arity, type, mode, determinism, bag) in the free
     E2660..E2689 range. *)
  | Reward_pubkey_credential ->
      ("CLOG-E2660", "CLOG-E2661", "CLOG-E2662", "CLOG-E2663", "CLOG-E2664")
  | Reward_script_credential ->
      ("CLOG-E2666", "CLOG-E2667", "CLOG-E2668", "CLOG-E2669", "CLOG-E2670")
  | Tx_pubkey_withdrawal ->
      ("CLOG-E2672", "CLOG-E2673", "CLOG-E2674", "CLOG-E2675", "CLOG-E2676")
  | Tx_script_withdrawal ->
      ("CLOG-E2678", "CLOG-E2679", "CLOG-E2680", "CLOG-E2681", "CLOG-E2682")
  | Withdrawal_count ->
      ("CLOG-E2684", "CLOG-E2685", "CLOG-E2686", "CLOG-E2687", "CLOG-E2688")
  (* ML (residual-closure R3 2026-10-08): the minting purpose boundary.
     Five-code signature blocks (arity, type, mode, determinism, bag) in
     the free E2961..E2978 range (E2961..E2999 verified unused repo-wide,
     including lode/, before assignment). *)
  | Mint_policy_id ->
      ("CLOG-E2961", "CLOG-E2962", "CLOG-E2963", "CLOG-E2964", "CLOG-E2965")
  | Tx_mint_asset ->
      ("CLOG-E2967", "CLOG-E2968", "CLOG-E2969", "CLOG-E2970", "CLOG-E2971")
  | Mint_asset_count ->
      ("CLOG-E2973", "CLOG-E2974", "CLOG-E2975", "CLOG-E2976", "CLOG-E2977")
  (* R4MV: the per-policy mint census. Five-code signature block in the
     free E2980..E2984 range (E2979 is the ML pairing guard; E2980..E2985
     verified unused repo-wide, including lode/, before assignment). *)
  | Mint_policy_asset_count ->
      ("CLOG-E2980", "CLOG-E2981", "CLOG-E2982", "CLOG-E2983", "CLOG-E2984")
  (* XL (residual-closure R3 wave 2, 2026-10-08): the certifying, voting,
     and proposing purpose boundaries. Five-code signature blocks (arity,
     type, mode, determinism, bag) in the free E3022..E3076 range
     (E3022..E3104 verified unused repo-wide, including lode/, before
     assignment; the scan gap walk found E3022..E3104 free at this lane's
     fork). *)
  | Cert_kind ->
      ("CLOG-E3022", "CLOG-E3023", "CLOG-E3024", "CLOG-E3025", "CLOG-E3026")
  | Cert_pubkey_credential ->
      ("CLOG-E3028", "CLOG-E3029", "CLOG-E3030", "CLOG-E3031", "CLOG-E3032")
  | Cert_script_credential ->
      ("CLOG-E3034", "CLOG-E3035", "CLOG-E3036", "CLOG-E3037", "CLOG-E3038")
  | Voter_role ->
      ("CLOG-E3041", "CLOG-E3042", "CLOG-E3043", "CLOG-E3044", "CLOG-E3045")
  | Voter_pubkey_credential ->
      ("CLOG-E3047", "CLOG-E3048", "CLOG-E3049", "CLOG-E3050", "CLOG-E3051")
  | Voter_script_credential ->
      ("CLOG-E3053", "CLOG-E3054", "CLOG-E3055", "CLOG-E3056", "CLOG-E3057")
  | Proposal_action ->
      ("CLOG-E3060", "CLOG-E3061", "CLOG-E3062", "CLOG-E3063", "CLOG-E3064")
  | Proposal_deposit ->
      ("CLOG-E3066", "CLOG-E3067", "CLOG-E3068", "CLOG-E3069", "CLOG-E3070")

let validate_declaration kind (declaration : Checked.declaration) =
  match validate_source_consistency kind declaration with
  | Some consistency_error -> Some consistency_error
  | None ->
      let source : Syntax.predicate_decl = declaration.source in
      let arity_code, type_code, mode_code, determinism_code, bag_code =
        validation_codes kind
      in
      let expected = expected_signature kind in
      if List.length declaration.arguments <> List.length expected then
        Some
          (error arity_code source.name.span
             (Printf.sprintf "`%s` requires exactly %d argument%s"
                (relation_name kind) (List.length expected)
                (if List.length expected = 1 then "" else "s")))
      else
        let rec arguments index expected checked =
          match (expected, checked) with
          | [], [] -> None
          | (expected_type, expected_mode) :: expected_rest,
            (argument : Checked.declaration_argument) :: checked_rest ->
              if argument.typ <> expected_type then
                Some
                  (error type_code argument.source.typ.span
                     (Printf.sprintf
                        "%s argument %d requires type `%s`"
                        (relation_name kind) index
                        (Checked.string_of_typ expected_type)))
              else if argument.mode <> expected_mode then
                Some
                  (error mode_code argument.source.mode.span
                     (Printf.sprintf "%s argument %d requires `%s`"
                        (relation_name kind) index
                        (Checked.string_of_mode expected_mode)))
              else arguments (index + 1) expected_rest checked_rest
          | _ -> Some (error arity_code source.name.span "reserved declaration arity is inconsistent")
        in
        match arguments 1 expected declaration.arguments with
        | Some argument_error -> Some argument_error
        | None when declaration.determinism <> expected_determinism kind ->
            let expected_name =
              match expected_determinism kind with
              | Checked.Det -> "det"
              | Checked.Semidet -> "semidet"
              | Checked.Multi -> "multi"
              | Checked.Nondet -> "nondet"
            in
            Some
              (error determinism_code source.determinism.span
                 (Printf.sprintf "%s requires `%s` determinism"
                    (relation_name kind) expected_name))
        | None when declaration.multiplicity <> Checked.Set ->
            let span =
              match source.multiplicity with
              | Some multiplicity -> multiplicity.span
              | None -> source.name.span
            in
            Some
              (error bag_code span
                 (Printf.sprintf "%s does not permit bag multiplicity"
                    (relation_name kind)))
        | None -> None

let atom_defines_reserved (atom : Checked.atom) =
  match (reserved_kind atom.predicate, reserved_kind atom.source.predicate.node) with
  | Some _, _ | _, Some _ -> true
  | None, None -> false

let source_defines_reserved program =
  List.find_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Fact atom when atom_defines_reserved atom ->
          Some (atom.source.predicate.span, "source Fact", atom.predicate)
      | Checked.Rule rule when atom_defines_reserved rule.head ->
          Some (rule.head.source.predicate.span, "source Rule head", rule.head.predicate)
      | Checked.Predicate _ | Checked.Fact _ | Checked.Rule _ | Checked.Query _ -> None)
    program

let source_syntax_defines_reserved (program : Syntax.program) =
  List.find_map
    (fun (statement : Syntax.statement Syntax.located) ->
      match statement.node with
      | Syntax.Fact atom when Option.is_some (reserved_kind atom.node.predicate.node) ->
          Some (atom.node.predicate.span, "source Fact", atom.node.predicate.node)
      | Syntax.Rule rule when Option.is_some (reserved_kind rule.head.node.predicate.node) ->
          Some (rule.head.node.predicate.span, "source Rule head", rule.head.node.predicate.node)
      | Syntax.Predicate _ | Syntax.Fact _ | Syntax.Rule _ | Syntax.Query _ -> None)
    program

let duplicate_code = function
  | Tx_signatory -> "CLOG-E2502"
  | Tx_validity_lower | Tx_output -> "CLOG-E2525"
  | Tx_validity_end -> "CLOG-E2948"
  | Tx_validity_strict_before -> "CLOG-E2953"
  | Tx_redeemer_int -> "CLOG-E2545"
  | Tx_output_value -> "CLOG-E2555"
  | Tx_output_lovelace -> "CLOG-E2561"
  | Tx_input_value -> "CLOG-E2567"
  | Tx_mint -> "CLOG-E2573"
  | Sum_output_asset -> "CLOG-E2579"
  | Sum_input_asset -> "CLOG-E2585"
  | Own_script_hash -> "CLOG-E2595"
  | Tx_output_at_script -> "CLOG-E2625"
  | Tx_output_lovelace_at_script -> "CLOG-E2631"
  | Tx_output_value_at_script -> "CLOG-E2637"
  | Tx_input_value_at_script -> "CLOG-E2643"
  | Sum_output_asset_at_script -> "CLOG-E2649"
  | Sum_input_asset_at_script -> "CLOG-E2656"
  | Tx_output_datum -> "CLOG-E2932"
  | Tx_output_datum_integer -> "CLOG-E2933"
  | Tx_output_datum_bytes -> "CLOG-E2934"
  | Reward_pubkey_credential -> "CLOG-E2665"
  | Reward_script_credential -> "CLOG-E2671"
  | Tx_pubkey_withdrawal -> "CLOG-E2677"
  | Tx_script_withdrawal -> "CLOG-E2683"
  | Withdrawal_count -> "CLOG-E2689"
  | Mint_policy_id -> "CLOG-E2966"
  | Tx_mint_asset -> "CLOG-E2972"
  | Mint_asset_count -> "CLOG-E2978"
  | Mint_policy_asset_count -> "CLOG-E2985"
  | Cert_kind -> "CLOG-E3027"
  | Cert_pubkey_credential -> "CLOG-E3033"
  | Cert_script_credential -> "CLOG-E3039"
  | Voter_role -> "CLOG-E3046"
  | Voter_pubkey_credential -> "CLOG-E3052"
  | Voter_script_credential -> "CLOG-E3058"
  | Proposal_action -> "CLOG-E3065"
  | Proposal_deposit -> "CLOG-E3071"

let validate_registry (program : Checked.program) =
  match source_defines_reserved program with
  | Some (span, source_kind, name) ->
      error "CLOG-E2508" span
        (Printf.sprintf "%s cannot define reserved relation `%s`" source_kind name)
  | None ->
      let declarations : (relation_kind * Checked.declaration) list =
        List.filter_map
          (fun declaration ->
            reserved_kind declaration.Checked.name
            |> Option.map (fun kind -> (kind, declaration)))
          (find_declarations program)
      in
      let rec check_unique (seen : (relation_kind * Checked.declaration) list) = function
        | [] -> Ok ()
        | (kind, (declaration : Checked.declaration)) :: rest ->
            if List.exists (fun (other, _) -> other = kind) seen then
              error (duplicate_code kind) declaration.Checked.span
                (Printf.sprintf "duplicate checked reserved `%s` declarations"
                   (relation_name kind))
            else check_unique ((kind, declaration) :: seen) rest
      in
      let* () = check_unique [] declarations in
      let find kind =
        List.find_map
          (fun (candidate, declaration) ->
            if candidate = kind then Some { kind; declaration } else None)
          declarations
      in
      match find Tx_signatory with
      | None ->
          error "CLOG-E2501" (declaration_span program)
            "missing exact lower-case `tx_signatory` declaration"
      | Some signatory ->
          let rec validate_all = function
            | [] -> Ok ()
            | (kind, declaration) :: rest ->
                (match validate_declaration kind declaration with
                | Some validation_error -> validation_error
                | None -> validate_all rest)
          in
          let* () = validate_all declarations in
          (* V-L: a summed-asset relation is computed over its enumeration
             table, so declaring it without that enumeration's exact
             declaration is a located registry error, never a
             silently-empty sum. *)
          let* () =
            match find Sum_output_asset, find Tx_output_value with
            | Some sum, None ->
                error "CLOG-E2586" sum.declaration.span
                  "sum_output_asset requires the exact `tx_output_value` \
                   declaration it sums over"
            | _ -> Ok ()
          in
          let* () =
            match find Sum_input_asset, find Tx_input_value with
            | Some sum, None ->
                error "CLOG-E2587" sum.declaration.span
                  "sum_input_asset requires the exact `tx_input_value` \
                   declaration it sums over"
            | _ -> Ok ()
          in
          (* I-L: the at-script summed relations are computed over their
             at-script enumeration tables under the same fail-closed guard
             as the pubkey-keyed sums. *)
          let* () =
            match find Sum_output_asset_at_script, find Tx_output_value_at_script with
            | Some sum, None ->
                error "CLOG-E2650" sum.declaration.span
                  "sum_output_asset_at_script requires the exact \
                   `tx_output_value_at_script` declaration it sums over"
            | _ -> Ok ()
          in
          let* () =
            match find Sum_input_asset_at_script, find Tx_input_value_at_script with
            | Some sum, None ->
                error "CLOG-E2657" sum.declaration.span
                  "sum_input_asset_at_script requires the exact \
                   `tx_input_value_at_script` declaration it sums over"
            | _ -> Ok ()
          in
          Ok
            {
              signatory;
              validity_lower = find Tx_validity_lower;
              validity_end = find Tx_validity_end;
              validity_strict_before = find Tx_validity_strict_before;
              output = find Tx_output;
              redeemer_int = find Tx_redeemer_int;
              output_value = find Tx_output_value;
              output_lovelace = find Tx_output_lovelace;
              input_value = find Tx_input_value;
              mint = find Tx_mint;
              sum_output = find Sum_output_asset;
              sum_input = find Sum_input_asset;
              own_script_hash = find Own_script_hash;
              output_at_script = find Tx_output_at_script;
              output_lovelace_at_script = find Tx_output_lovelace_at_script;
              output_value_at_script = find Tx_output_value_at_script;
              input_value_at_script = find Tx_input_value_at_script;
              sum_output_at_script = find Sum_output_asset_at_script;
              sum_input_at_script = find Sum_input_asset_at_script;
              output_datum = find Tx_output_datum;
              output_datum_integer = find Tx_output_datum_integer;
              output_datum_bytes = find Tx_output_datum_bytes;
              reward_pubkey_credential = find Reward_pubkey_credential;
              reward_script_credential = find Reward_script_credential;
              pubkey_withdrawal = find Tx_pubkey_withdrawal;
              script_withdrawal = find Tx_script_withdrawal;
              withdrawal_count = find Withdrawal_count;
              mint_policy_id = find Mint_policy_id;
              mint_asset = find Tx_mint_asset;
              mint_asset_count = find Mint_asset_count;
              mint_policy_asset_count = find Mint_policy_asset_count;
              cert_kind = find Cert_kind;
              cert_pubkey_credential = find Cert_pubkey_credential;
              cert_script_credential = find Cert_script_credential;
              voter_role = find Voter_role;
              voter_pubkey_credential = find Voter_pubkey_credential;
              voter_script_credential = find Voter_script_credential;
              proposal_action = find Proposal_action;
              proposal_deposit = find Proposal_deposit;
              all = List.map (fun (kind, declaration) -> { kind; declaration }) declarations;
            }

let validate_checked_program program =
  match validate_registry program with
  | Ok registry -> Ok registry.signatory
  | Error _ as error -> error

let convert_planner_error (error : Planner.error) =
  { code = error.code; span = error.span; message = error.message }

let value_for value =
  Fact_catalog.Named
    {
      type_name = "payment_key_hash";
      atom = Cabol_kernel.Types.Pub_key_hash.to_string value;
    }

(* V-L (gap-closure 2026-10-03) value-relation fixtures. An asset row is
   (party, currency_symbol, token_name, quantity); a mint row is
   (currency_symbol, token_name, quantity) with negative quantities meaning
   burns. Malformed asset structure fails the analyze step (CLOG-E2513):
   the fail-closed law makes a broken fixture a located check error, never
   a silently-enumerable wrong row. Lovelace is not an asset row — it has
   the dedicated tx_output/tx_output_lovelace relations. *)
let policy_id_hex_error name =
  Printf.sprintf
    "%s fixture currency symbol must be exactly 56 hexadecimal characters \
     (28 bytes)" name

let token_name_hex_error name =
  Printf.sprintf
    "%s fixture token name must be 0-64 hexadecimal characters (0-32 bytes)"
    name

(* I-L: a script-party fixture hash is a 28-byte credential payload, the
   same width discipline as the payment_key_hash/policy_id fixtures. *)
let script_hash_hex_error name =
  Printf.sprintf
    "%s fixture script hash must be exactly 56 hexadecimal characters \
     (28 bytes)" name

let validate_hex ~span ~relation_name ~kind value =
  let length = String.length value in
  let exact =
    match kind with
    | `Policy_id | `Script_hash -> length = 56
    | `Token_name -> length <= 64 && length mod 2 = 0
  in
  let message =
    match kind with
    | `Policy_id -> policy_id_hex_error relation_name
    | `Token_name -> token_name_hex_error relation_name
    | `Script_hash -> script_hash_hex_error relation_name
  in
  if exact && String.for_all Checked.is_hex_digit value then Ok ()
  else error "CLOG-E2513" span message

(* Quoted currency_symbol/token_name literals are hex spellings of bytes,
   and the checked/execution literal paths decode them; the fixture rows
   must canonicalize to the same decoded bytes so a quoted-literal join
   matches the fixture row exactly (atoms stay the opaque-atom contract). *)
let decode_asset_atom kind text =
  match kind with
  | `Policy_id -> Checked.decode_hex_nominal_literal "currency_symbol" text
  | `Token_name -> Checked.decode_hex_nominal_literal "token_name" text

let asset_fixture_tuple kind (party, currency_symbol, token_name, quantity) =
  let name = relation_name kind in
  let* () =
    validate_hex ~span:default_span ~relation_name:name ~kind:`Policy_id
      currency_symbol
  in
  let* () =
    validate_hex ~span:default_span ~relation_name:name ~kind:`Token_name
      token_name
  in
  let* policy =
    match decode_asset_atom `Policy_id currency_symbol with
    | Ok policy -> Ok policy
    | Error message -> error "CLOG-E2513" default_span message
  in
  let* token =
    match decode_asset_atom `Token_name token_name with
    | Ok token -> Ok token
    | Error message -> error "CLOG-E2513" default_span message
  in
  Ok
    [
      value_for party;
      Fact_catalog.Named { type_name = "currency_symbol"; atom = policy };
      Fact_catalog.Named { type_name = "token_name"; atom = token };
      Fact_catalog.Integer quantity;
    ]

let mint_fixture_tuple ~relation_name (currency_symbol, token_name, quantity) =
  let* () =
    validate_hex ~span:default_span ~relation_name ~kind:`Policy_id
      currency_symbol
  in
  let* () =
    validate_hex ~span:default_span ~relation_name ~kind:`Token_name
      token_name
  in
  let* policy =
    match decode_asset_atom `Policy_id currency_symbol with
    | Ok policy -> Ok policy
    | Error message -> error "CLOG-E2513" default_span message
  in
  let* token =
    match decode_asset_atom `Token_name token_name with
    | Ok token -> Ok token
    | Error message -> error "CLOG-E2513" default_span message
  in
  Ok
    [
      Fact_catalog.Named { type_name = "currency_symbol"; atom = policy };
      Fact_catalog.Named { type_name = "token_name"; atom = token };
      Fact_catalog.Integer quantity;
    ]

let asset_fixture_rows kind fixtures =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | fixture :: rest ->
        let* tuple = asset_fixture_tuple kind fixture in
        loop (tuple :: acc) rest
  in
  loop [] fixtures

let mint_fixture_rows ~relation_name fixtures =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | fixture :: rest ->
        let* tuple = mint_fixture_tuple ~relation_name fixture in
        loop (tuple :: acc) rest
  in
  loop [] fixtures

(* I-L (gap-closure 2026-10-03): script-party fixture values canonicalize to
   the decoded 28-byte credential payload — exactly the value a quoted
   `script_hash` literal decodes to at a goal — so a context-derived
   credential (own_script_hash, or the script column of an at-script row)
   and a datum-declared credential join bytewise by unification. Malformed
   fixture structure fails the analyze step (CLOG-E2513): fail-closed, never
   a silently-unjoinable row. *)
let script_hash_fixture_value ~relation_name
    (handle : Cabol_kernel.Types.Script_hash.t) =
  let text = Cabol_kernel.Types.Script_hash.to_string handle in
  let* () =
    validate_hex ~span:default_span ~relation_name ~kind:`Script_hash text
  in
  match Checked.decode_hex_nominal_literal "script_hash" text with
  | Ok decoded -> Ok (Fact_catalog.Named { type_name = "script_hash"; atom = decoded })
  | Error message -> error "CLOG-E2513" default_span message

let script_party_fixture_tuple kind (script_hash, quantity) =
  let name = relation_name kind in
  let* party = script_hash_fixture_value ~relation_name:name script_hash in
  Ok [ party; Fact_catalog.Integer quantity ]

let script_asset_fixture_tuple kind (script_hash, currency_symbol, token_name, quantity) =
  let name = relation_name kind in
  let* party = script_hash_fixture_value ~relation_name:name script_hash in
  let* () =
    validate_hex ~span:default_span ~relation_name:name ~kind:`Policy_id
      currency_symbol
  in
  let* () =
    validate_hex ~span:default_span ~relation_name:name ~kind:`Token_name
      token_name
  in
  let* policy =
    match decode_asset_atom `Policy_id currency_symbol with
    | Ok policy -> Ok policy
    | Error message -> error "CLOG-E2513" default_span message
  in
  let* token =
    match decode_asset_atom `Token_name token_name with
    | Ok token -> Ok token
    | Error message -> error "CLOG-E2513" default_span message
  in
  Ok
    [
      party;
      Fact_catalog.Named { type_name = "currency_symbol"; atom = policy };
      Fact_catalog.Named { type_name = "token_name"; atom = token };
      Fact_catalog.Integer quantity;
    ]

let script_party_fixture_rows kind fixtures =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | fixture :: rest ->
        let* tuple = script_party_fixture_tuple kind fixture in
        loop (tuple :: acc) rest
  in
  loop [] fixtures

let script_asset_fixture_rows kind fixtures =
  let rec loop acc = function
    | [] -> Ok (List.rev acc)
    | fixture :: rest ->
        let* tuple = script_asset_fixture_tuple kind fixture in
        loop (tuple :: acc) rest
  in
  loop [] fixtures

(* XR (gap-closure 2026-10-03): the rewarding purpose boundary fixtures. A
   V3 stake credential is a pubkey credential or a script credential — the
   REWARDING ScriptInfo carries exactly one, and the withdrawals map keys
   each stake credential at most once. Identity comes from the context
   fixture only (FAM-2): no source fact can fabricate it (the reserved
   definition refusal covers the family), and a fixture value canonicalizes
   to its decoded 28-byte payload exactly like the I-L script-party values,
   so a quoted typed constant (the datum-declared credential) joins
   bytewise. *)
type stake_credential =
  | Pubkey_stake of Cabol_kernel.Types.Pub_key_hash.t
  | Script_stake of Cabol_kernel.Types.Script_hash.t

let stake_credential_equal left right =
  match (left, right) with
  | Pubkey_stake left_pkh, Pubkey_stake right_pkh ->
      Cabol_kernel.Types.Pub_key_hash.equal left_pkh right_pkh
  | Script_stake left_sh, Script_stake right_sh ->
      Cabol_kernel.Types.Script_hash.equal left_sh right_sh
  | (Pubkey_stake _, Script_stake _) | (Script_stake _, Pubkey_stake _) ->
      false

let pubkey_hash_fixture_value ~relation_name
    (handle : Cabol_kernel.Types.Pub_key_hash.t) =
  let text = Cabol_kernel.Types.Pub_key_hash.to_string handle in
  let* () =
    validate_hex ~span:default_span ~relation_name ~kind:`Script_hash text
  in
  match Checked.decode_hex_nominal_literal "payment_key_hash" text with
  | Ok decoded -> Ok (Fact_catalog.Named { type_name = "payment_key_hash"; atom = decoded })
  | Error message -> error "CLOG-E2513" default_span message

let withdrawal_amount_error =
  "withdrawals fixture amount must be non-negative; a withdrawal claims \
   lovelace, and a negative amount is malformed value structure"

let withdrawal_duplicate_error =
  "withdrawals fixture repeats a stake credential; the withdrawals map \
   carries each stake credential at most once, and a repeated key would \
   make the keyed read ambiguous"

(* Fail-closed withdrawals fixture law: negative amounts and repeated stake
   credentials are located analyze errors, never silently-enumerable wrong
   rows. Pubkey and script credentials are distinct stake credentials even
   at equal payload bytes (the V3 Credential constructor differs). *)
let withdrawals_fixture_rows ~span fixtures =
  let rec validate seen = function
    | [] -> Ok (List.rev seen)
    | (credential, amount) :: rest ->
        if Z.sign amount < 0 then error "CLOG-E2692" span withdrawal_amount_error
        else if
          List.exists
            (fun (seen_credential, _) ->
              stake_credential_equal seen_credential credential)
            seen
        then error "CLOG-E2693" span withdrawal_duplicate_error
        else validate ((credential, amount) :: seen) rest
  in
  let* validated = validate [] fixtures in
  let rec loop pubkey_rows script_rows = function
    | [] -> Ok (List.rev pubkey_rows, List.rev script_rows)
    | (credential, amount) :: rest -> (
        match credential with
        | Pubkey_stake pkh ->
            let* party =
              pubkey_hash_fixture_value ~relation_name:"tx_pubkey_withdrawal"
                pkh
            in
            loop
              ([ party; Fact_catalog.Integer amount ] :: pubkey_rows)
              script_rows rest
        | Script_stake sh ->
            let* party =
              script_hash_fixture_value ~relation_name:"tx_script_withdrawal" sh
            in
            loop pubkey_rows
              ([ party; Fact_catalog.Integer amount ] :: script_rows)
              rest)
  in
  let* pubkey_rows, script_rows = loop [] [] validated in
  Ok (validated, pubkey_rows, script_rows)

(* XL (residual-closure R3 wave 2, 2026-10-08): the certifying, voting, and
   proposing purpose-boundary fixtures. The CERTIFYING ScriptInfo carries
   [Constr 3 [Integer index; TxCert]] — the fixture is (cert kind tag,
   credential payload); the VOTING ScriptInfo carries [Constr 4 [Voter]] —
   (role tag, key payload); the PROPOSING ScriptInfo carries
   [Constr 5 [Integer index; ProposalProcedure]] — (governance-action tag,
   deposit). Fail-closed fixture laws: a negative tag or deposit is a
   located analyze error (an index/role/action position is non-negative by
   construction; a deposit is a Coin), and a credential payload rides the
   shared 56-hex width law (CLOG-E2513) — never a silently-enumerable wrong
   row. A stake-pool voter's payload is the bare pool key hash; at the
   ScriptInfo data level it is the same 28-byte pubkey-domain bytestring a
   pubkey credential carries, so it rides the pubkey payload type
   (disclosed in the registry limitation and the lane report). *)

let cert_kind_negative_error =
  "certifying certificate fixture kind tag must be non-negative; an index \
   into the TxCert constructor family is non-negative by construction"

let voter_role_negative_error =
  "voter fixture role tag must be non-negative; an index into the Voter \
   constructor family is non-negative by construction"

let proposal_action_negative_error =
  "proposal fixture governance-action tag must be non-negative; an index \
   into the GovAction constructor family is non-negative by construction"

let proposal_deposit_negative_error =
  "proposal fixture deposit must be non-negative; a deposit is a Coin and a \
   negative Coin is malformed value structure"

(* One certificate / voter / proposal per ScriptInfo: the fixture is a
   single payload, and each purpose head view materializes exactly one row
   when the payload matches the view's kind. *)
let credential_fixture_rows ~span (tag, credential) ~tag_code ~tag_error
    ~pubkey_relation ~script_relation =
  if Z.sign tag < 0 then error tag_code span tag_error
  else
    match credential with
    | Pubkey_stake pkh ->
        let* value =
          pubkey_hash_fixture_value ~relation_name:pubkey_relation pkh
        in
        Ok (tag, Some [ value ], None)
    | Script_stake sh ->
        let* value =
          script_hash_fixture_value ~relation_name:script_relation sh
        in
        Ok (tag, None, Some [ value ])

let certifying_cert_fixture_rows ~span ((kind, credential) : int * stake_credential)
    =
  credential_fixture_rows ~span (Z.of_int kind, credential)
    ~tag_code:"CLOG-E3073" ~tag_error:cert_kind_negative_error
    ~pubkey_relation:"cert_pubkey_credential"
    ~script_relation:"cert_script_credential"

let voter_fixture_rows ~span ((role, credential) : int * stake_credential) =
  credential_fixture_rows ~span (Z.of_int role, credential)
    ~tag_code:"CLOG-E3074" ~tag_error:voter_role_negative_error
    ~pubkey_relation:"voter_pubkey_credential"
    ~script_relation:"voter_script_credential"

let proposal_fixture_rows ~span ((action, deposit) : int * Z.t) =
  if Z.sign (Z.of_int action) < 0 then
    error "CLOG-E3075" span proposal_action_negative_error
  else if Z.sign deposit < 0 then
    error "CLOG-E3076" span proposal_deposit_negative_error
  else Ok ([ Fact_catalog.Integer (Z.of_int action) ], deposit)

(* D-L (gap-closure 2026-10-03) output-datum fixtures. One fixture row is
   (party, constructor tag, fields): the raw Constr datum the tx output at
   that party carries. A field is an Integer or raw bytes; the datum read
   relations project one typed row per field. Fail-closed fixture law: a
   malformed fixture (negative tag, unbounded field count, a datum without
   an output to attach to, a datum party that is not an output party, more
   datum rows than outputs for a party, or an ambiguous repeated
   (party, tag) with different fields) fails the analyze step with a
   located diagnostic, never a silently-enumerable wrong row. *)
type datum_field = Datum_integer of Z.t | Datum_bytes of string

type output_datum_fixture =
  Cabol_kernel.Types.Pub_key_hash.t * Z.t * datum_field list

let max_datum_fields = Z.of_int 8

let datum_tag_negative_error =
  "tx_output_datum fixture constructor tag must be non-negative"

let datum_fields_overflow_error =
  Printf.sprintf
    "tx_output_datum fixture carries more than %s fields; the teaching \
     datum model is bounded like every enumeration (explicit bound, LD-D3)"
    (Z.to_string max_datum_fields)

let datum_without_outputs_error =
  "output datum fixtures require the tx_output outputs fixture; there is \
   no output for the datum to attach to"

let datum_party_not_output_error =
  "tx_output_datum fixture party is not an outputs fixture party; a datum \
   can only attach to an output of its own party"

let datum_more_than_outputs_error =
  "tx_output_datum fixture gives a party more datum rows than outputs; an \
   output carries at most one datum"

let datum_ambiguous_repeat_error =
  "tx_output_datum fixture repeats a (party, tag) datum with different \
   fields; the tag-keyed read would be ambiguous and fails closed"

(* Structural datum-field equality with exact Z arithmetic (never the
   polymorphic compare, whose result on Z.t internals is not mathematical
   equality). *)
let rec datum_fields_equal left right =
  match (left, right) with
  | [], [] -> true
  | Datum_integer a :: left_rest, Datum_integer b :: right_rest ->
      Z.equal a b && datum_fields_equal left_rest right_rest
  | Datum_bytes a :: left_rest, Datum_bytes b :: right_rest ->
      String.equal a b && datum_fields_equal left_rest right_rest
  | _ -> false

let datum_fixture_error span code message = error code span message

let datum_fixture_rows ~span ~outputs fixtures =
  let output_parties =
    match outputs with
    | None -> []
    | Some values -> List.map fst values
  in
  let party_occurs party =
    List.exists
      (fun output_party ->
        Cabol_kernel.Types.Pub_key_hash.equal output_party party)
      output_parties
  in
  let party_output_count party =
    List.fold_left
      (fun count (output_party, _) ->
        if Cabol_kernel.Types.Pub_key_hash.equal output_party party then
          Z.succ count
        else count)
      Z.zero (Option.value outputs ~default:[])
  in
  let seen_lookup party tag seen =
    let rec loop = function
      | [] -> None
      | (party', tag', fields) :: rest ->
          if Cabol_kernel.Types.Pub_key_hash.equal party' party && Z.equal tag' tag
          then Some fields
          else loop rest
    in
    loop seen
  in
  let rec validate seen acc = function
    | [] -> Ok (List.rev acc)
    | (party, tag, fields) :: rest ->
        if Z.sign tag < 0 then
          datum_fixture_error span "CLOG-E2935" datum_tag_negative_error
        else if Z.compare (Z.of_int (List.length fields)) max_datum_fields > 0 then
          datum_fixture_error span "CLOG-E2936" datum_fields_overflow_error
        else if outputs = None then
          datum_fixture_error span "CLOG-E2937" datum_without_outputs_error
        else if not (party_occurs party) then
          datum_fixture_error span "CLOG-E2938" datum_party_not_output_error
        else
          (match seen_lookup party tag seen with
           | Some previous_fields when not (datum_fields_equal previous_fields fields) ->
               datum_fixture_error span "CLOG-E2942" datum_ambiguous_repeat_error
           | Some _ -> validate seen ((party, tag, fields) :: acc) rest
           | None ->
               validate ((party, tag, fields) :: seen)
                 ((party, tag, fields) :: acc) rest)
  in
  let* validated = validate [] [] fixtures in
  let* () =
    (* Order-insensitive: a party's datum rows are totaled across the whole
       fixture list, never per contiguous run — an interleaved listing
       [(a,..); (b,..); (a,..)] states the same fixtures as the grouped one
       and must reach the same verdict (an output carries at most one
       datum, CLOG-E2939). *)
    let rec add_party counts party =
      match counts with
      | [] -> [ (party, Z.one) ]
      | (counted_party, count) :: rest ->
          if Cabol_kernel.Types.Pub_key_hash.equal counted_party party then
            (counted_party, Z.succ count) :: rest
          else (counted_party, count) :: add_party rest party
    in
    let rec close_out = function
      | [] -> Ok ()
      | (party, datum_count) :: rest ->
          let* () =
            if Z.compare datum_count (party_output_count party) > 0 then
              datum_fixture_error span "CLOG-E2939"
                datum_more_than_outputs_error
            else Ok ()
          in
          close_out rest
    in
    close_out
      (List.fold_left
         (fun counts (party, _, _) -> add_party counts party)
         [] validated)
  in
  let tag_rows =
    List.map
      (fun (party, tag, _) ->
        [ value_for party; Fact_catalog.Integer tag ])
      validated
  in
  let integer_rows =
    List.concat_map
      (fun (party, tag, fields) ->
        List.mapi
          (fun index field ->
            match field with
            | Datum_integer value ->
                Some
                  [ value_for party; Fact_catalog.Integer tag;
                    Fact_catalog.Integer (Z.of_int index);
                    Fact_catalog.Integer value ]
            | Datum_bytes _ -> None)
          fields
        |> List.filter_map (fun row -> row))
      validated
  in
  let bytes_rows =
    List.concat_map
      (fun (party, tag, fields) ->
        List.mapi
          (fun index field ->
            match field with
            | Datum_bytes value ->
                Some
                  [ value_for party; Fact_catalog.Integer tag;
                    Fact_catalog.Integer (Z.of_int index);
                    Fact_catalog.String value ]
            | Datum_integer _ -> None)
          fields
        |> List.filter_map (fun row -> row))
      validated
  in
  Ok (tag_rows, integer_rows, bytes_rows)

(* D-L: a datum field read takes its constructor tag and field index as In
   arguments. A negative integer literal in either position is a malformed
   read — an index into a Constr's field list is non-negative by
   construction — and is a located check error at the literal's span, never
   a silently-empty enumeration. Bound variables stay dynamic (a policy may
   demand the tag the continuation output actually carries). *)
let reject_negative_datum_read_literal ~relation_name ~position_name code
    (term : Checked.term) =
  match term.source with
  | Syntax.Integer_literal value when Z.sign value < 0 ->
      error code term.span
        (Printf.sprintf
           "%s %s must be a non-negative integer literal or a bound \
            variable; found %s"
           relation_name position_name (Z.to_string value))
  | _ -> Ok ()

let validate_datum_read_goals (program : Checked.program) =
  let check_goal (goal : Checked.goal) =
    let kind = reserved_kind goal.atom.predicate in
    match kind with
    | Some (Tx_output_datum_integer | Tx_output_datum_bytes) -> (
        let relation_name = goal.atom.predicate in
        match goal.atom.arguments with
        | _party :: tag :: index :: _ ->
            let* () =
              reject_negative_datum_read_literal ~relation_name
                ~position_name:"constructor tag" "CLOG-E2940" tag
            in
            reject_negative_datum_read_literal ~relation_name
              ~position_name:"field index" "CLOG-E2941" index
        | _ ->
            (* Arity is owned by the registry declaration check; this walk
               only narrows the In literal domain. *)
            Ok ())
    | _ -> Ok ()
  in
  let rec first_error = function
    | [] -> Ok ()
    | goal :: rest ->
        let* () = check_goal goal in
        first_error rest
  in
  List.filter_map
    (fun (statement : Checked.statement) ->
      match statement.form with
      | Checked.Rule rule -> Some rule.body
      (* A top-level query goal is a datum read too: its negative
         tag/index literals get the same located diagnostic as a rule
         body's (execution alone would fail closed without naming the
         malformed literal). *)
      | Checked.Query query -> Some query.goals
      | Checked.Predicate _ | Checked.Fact _ -> None)
    program
  |> List.concat
  |> first_error

let external_id kind index value =
  Printf.sprintf "external:%s:index=%s:value=%s" (relation_name kind)
    (Z.to_string index) (Fact_catalog.string_of_value value)

let materialize_signatories ~span ~finite_bound values :
    (external_relation, error) result =
  let rec loop index admitted_count (rows : external_row list)
      (duplicates : external_duplicate list)
      (retained : (Cabol_kernel.Types.Pub_key_hash.t * string) list) = function
    | [] ->
        let relation : external_relation =
          {
            kind = Tx_signatory;
            finite_bound;
            source_occurrence_count = index;
            admitted_count;
            rows = List.rev rows;
            duplicates = List.rev duplicates;
          }
        in
        Ok relation
    | opaque_value :: rest ->
        let occurrence_count = Z.add index Z.one in
        if Z.compare occurrence_count finite_bound > 0 then
          error "CLOG-E2511" span
            (Printf.sprintf
               "tx_signatory fixture index %s exceeds finite bound %s"
               (Z.to_string index) (Z.to_string finite_bound))
        else
          let origin = { relation = Tx_signatory; fixture_index = index; opaque_value } in
          let value = value_for opaque_value in
          let row_id = external_id Tx_signatory index value in
          match
            List.find_opt
              (fun (retained_value, _) ->
                Cabol_kernel.Types.Pub_key_hash.equal retained_value opaque_value)
              retained
          with
          | Some (_, retained_row_id) ->
              loop (Z.add index Z.one) admitted_count rows
                ({ origin; retained_row_id } :: duplicates) retained rest
          | None ->
              loop (Z.add index Z.one) (Z.add admitted_count Z.one)
                ({ id = row_id; value; origin } :: rows) duplicates
                ((opaque_value, row_id) :: retained) rest
  in
  loop Z.zero Z.zero [] [] [] values

let typed_external_id kind index values =
  Printf.sprintf "external:%s:index=%s:tuple=%s" (relation_name kind)
    (Z.to_string index) (Fact_catalog.string_of_tuple values)

let value_equal left right =
  match left, right with
  | Fact_catalog.Integer left, Fact_catalog.Integer right -> Z.equal left right
  | Fact_catalog.String left, Fact_catalog.String right -> String.equal left right
  | Fact_catalog.Named left, Fact_catalog.Named right ->
      String.equal left.type_name right.type_name
      && String.equal left.atom right.atom
  | Fact_catalog.Integer _, (Fact_catalog.String _ | Fact_catalog.Named _)
  | Fact_catalog.String _, (Fact_catalog.Integer _ | Fact_catalog.Named _)
  | Fact_catalog.Named _, (Fact_catalog.Integer _ | Fact_catalog.String _) ->
      false

let tuple_equal left right =
  List.length left = List.length right && List.for_all2 value_equal left right

let empty_typed_external_relation kind finite_bound =
  {
    kind;
    finite_bound;
    source_occurrence_count = Z.zero;
    admitted_count = Z.zero;
    rows = [];
    duplicates = [];
  }

(* L97 (user decision 2026-11-14, "every output counts"): the tx_output
   tables model the ledger outputs list, whose row identity includes the
   output index — two byte-identical outputs are distinct UTxOs and both
   pay. Every fixture occurrence is therefore admitted as its own row (the
   row id already carries the fixture index, so rows are distinct by
   index); a sum over the rows counts every output. All other tables keep
   Set materialization. *)
let admits_ledger_rows = function Tx_output | Tx_output_lovelace -> true | _ -> false

let materialize_typed ~span ~kind ~finite_bound values :
    (typed_external_relation, error) result =
  let ledger_rows = admits_ledger_rows kind in
  let rec loop index admitted_count (rows : typed_external_row list)
      (duplicates : typed_external_duplicate list)
      (retained : (Fact_catalog.tuple * string) list) = function
    | [] ->
        let relation : typed_external_relation =
          {
            kind;
            finite_bound;
            source_occurrence_count = index;
            admitted_count;
            rows = List.rev rows;
            duplicates = List.rev duplicates;
          }
        in
        Ok relation
    | values :: rest ->
        let occurrence_count = Z.add index Z.one in
        if Z.compare occurrence_count finite_bound > 0 then
          error "CLOG-E2511" span
            (Printf.sprintf "%s fixture index %s exceeds finite bound %s"
               (relation_name kind) (Z.to_string index) (Z.to_string finite_bound))
        else
          let origin = { relation = kind; fixture_index = index; fixture_values = values } in
          let row_id = typed_external_id kind index values in
          match
            (if ledger_rows then None
             else
               List.find_opt
                 (fun (retained_values, _) -> tuple_equal retained_values values)
                 retained)
          with
          | Some (_, retained_row_id) ->
              loop (Z.add index Z.one) admitted_count rows
                ({ origin; retained_row_id } :: duplicates) retained rest
          | None ->
              loop (Z.add index Z.one) (Z.add admitted_count Z.one)
                ({ id = row_id; values; origin } :: rows) duplicates
                ((values, row_id) :: retained) rest
  in
  loop Z.zero Z.zero [] [] [] values

let planner_predicate (planner : Planner.t) kind span =
  match
    List.find_opt
      (fun (predicate : Planner.predicate_plan) ->
        String.equal predicate.name (relation_name kind))
      planner.predicates
  with
  | Some predicate -> Ok predicate
  | None ->
      error "CLOG-E2510" span
        (Printf.sprintf "planner did not produce `%s`" (relation_name kind))

let analyze_checked_impl ~bounds ?(signatories = []) ?validity_lower ?validity_upper ?outputs
    ?redeemer_int ?output_assets ?input_assets ?mint ?minting_policy ?own_script_hash
    ?outputs_at_script ?output_assets_at_script ?input_assets_at_script
    ?output_datums ?reward_credential ?withdrawals ?certifying_cert ?voter
    ?proposal_procedure checked_program =
          let* registry = validate_registry checked_program in
          let* () = validate_datum_read_goals checked_program in
          let* () =
            match validity_lower, registry.validity_lower with
            | None, _ | Some _, Some _ -> Ok ()
            | Some _, None ->
                error "CLOG-E2512" (declaration_span checked_program)
                  "provided tx_validity_lower fixture has no exact declaration"
          in
          (* T-L: a provided upper-bound fixture is admissible exactly when
             the program observes the interval's upper half — the readable
             [tx_validity_end] view or the strict fence. Absent fixture =
             the infinite-upper-bound corner: both views fail closed
             (empty table / FALSE fence), never a default bound. *)
          let* () =
            match validity_upper, registry.validity_end, registry.validity_strict_before with
            | None, _, _ -> Ok ()
            | Some _, Some _, _ | Some _, _, Some _ -> Ok ()
            | Some _, None, None ->
                error "CLOG-E2512" (declaration_span checked_program)
                  "provided tx_validity_end fixture has no exact declaration"
          in
          let* () =
            match outputs, registry.output, registry.output_lovelace with
            | None, _, _ | Some _, Some _, _ | Some _, _, Some _ -> Ok ()
            | Some _, None, None ->
                error "CLOG-E2512" (declaration_span checked_program)
                  "provided tx_output fixture has no exact declaration"
          in
          let* () =
            match redeemer_int, registry.redeemer_int with
            | None, _ | Some _, Some _ -> Ok ()
            | Some _, None ->
                error "CLOG-E2546" (declaration_span checked_program)
                  "provided tx_redeemer_int fixture has no exact declaration"
          in
          let* () =
            match output_assets, registry.output_value with
            | None, _ | Some _, Some _ -> Ok ()
            | Some _, None ->
                error "CLOG-E2512" (declaration_span checked_program)
                  "provided tx_output_value fixture has no exact declaration"
          in
          let* () =
            match input_assets, registry.input_value with
            | None, _ | Some _, Some _ -> Ok ()
            | Some _, None ->
                error "CLOG-E2512" (declaration_span checked_program)
                  "provided tx_input_value fixture has no exact declaration"
          in
          let* () =
            match (mint, registry.mint, registry.mint_asset,
                   registry.mint_asset_count, registry.mint_policy_asset_count) with
            | None, _, _, _, _ -> Ok ()
            | ( Some _, Some _, _, _, _
              | Some _, _, Some _, _, _
              | Some _, _, _, Some _, _
              | Some _, _, _, _, Some _ ) ->
                Ok ()
            | Some _, None, None, None, None ->
                error "CLOG-E2512" (declaration_span checked_program)
                  "provided tx_mint fixture has no exact tx_mint / \
                   tx_mint_asset / mint_asset_count / \
                   mint_policy_asset_count declaration"
          in
          (* ML: fixture/declaration pairing guard for the minting purpose
             head, mirroring the XR reward-credential guard. A MINTING
             ScriptInfo fixture supplied without the exact `mint_policy_id`
             declaration is a located error, never a silently-ignored
             purpose. *)
          let* () =
            match minting_policy, registry.mint_policy_id with
            | None, _ | Some _, Some _ -> Ok ()
            | Some _, None ->
                error "CLOG-E2979" (declaration_span checked_program)
                  "provided minting policy fixture has no exact \
                   mint_policy_id declaration"
          in
          (* XL: fixture/declaration pairing guards for the certifying,
             voting, and proposing purpose boundaries, mirroring the ML
             minting-policy guard. A fixture supplied without its family's
             exact declaration is a located error, never a silently-ignored
             purpose. *)
          let* () =
            match certifying_cert, registry.cert_kind,
                  registry.cert_pubkey_credential,
                  registry.cert_script_credential
            with
            | None, _, _, _ -> Ok ()
            | ( Some _, Some _, _, _
              | Some _, _, Some _, _
              | Some _, _, _, Some _ ) ->
                Ok ()
            | Some _, None, None, None ->
                error "CLOG-E3040" (declaration_span checked_program)
                  "provided certifying certificate fixture has no exact \
                   cert_kind / cert_pubkey_credential / \
                   cert_script_credential declaration"
          in
          let* () =
            match voter, registry.voter_role, registry.voter_pubkey_credential,
                  registry.voter_script_credential
            with
            | None, _, _, _ -> Ok ()
            | ( Some _, Some _, _, _
              | Some _, _, Some _, _
              | Some _, _, _, Some _ ) ->
                Ok ()
            | Some _, None, None, None ->
                error "CLOG-E3059" (declaration_span checked_program)
                  "provided voter fixture has no exact voter_role / \
                   voter_pubkey_credential / voter_script_credential \
                   declaration"
          in
          let* () =
            match proposal_procedure, registry.proposal_action,
                  registry.proposal_deposit
            with
            | None, _, _ -> Ok ()
            | Some _, Some _, _ | Some _, _, Some _ -> Ok ()
            | Some _, None, None ->
                error "CLOG-E3072" (declaration_span checked_program)
                  "provided proposal fixture has no exact proposal_action / \
                   proposal_deposit declaration"
          in
          (* I-L: fixture/declaration pairing guards for the own-script
             identity relations, mirroring the V-L value-relation guards. A
             fixture supplied without its exact declaration is a located
             error, never a silently-empty table. *)
          let* () =
            match own_script_hash, registry.own_script_hash with
            | None, _ | Some _, Some _ -> Ok ()
            | Some _, None ->
                error "CLOG-E2596" (declaration_span checked_program)
                  "provided own_script_hash fixture has no exact declaration"
          in
          let* () =
            match outputs_at_script, registry.output_at_script,
                  registry.output_lovelace_at_script
            with
            | None, _, _ | Some _, Some _, _ | Some _, _, Some _ -> Ok ()
            | Some _, None, None ->
                error "CLOG-E2512" (declaration_span checked_program)
                  "provided tx_output_at_script fixture has no exact \
                   declaration"
          in
          let* () =
            match output_assets_at_script, registry.output_value_at_script with
            | None, _ | Some _, Some _ -> Ok ()
            | Some _, None ->
                error "CLOG-E2512" (declaration_span checked_program)
                  "provided tx_output_value_at_script fixture has no exact \
                   declaration"
          in
          let* () =
            match input_assets_at_script, registry.input_value_at_script with
            | None, _ | Some _, Some _ -> Ok ()
            | Some _, None ->
                error "CLOG-E2512" (declaration_span checked_program)
                  "provided tx_input_value_at_script fixture has no exact \
                   declaration"
          in
          let* () =
            match output_datums with
            | None -> Ok ()
            | Some _ ->
                if
                  Option.is_some registry.output_datum
                  || Option.is_some registry.output_datum_integer
                  || Option.is_some registry.output_datum_bytes
                then Ok ()
                else
                  error "CLOG-E2512" (declaration_span checked_program)
                    "provided output datum fixture has no exact \
                     tx_output_datum declaration"
          in
          (* XR: fixture/declaration pairing guards for the rewarding
             purpose boundary, mirroring the I-L own-credential and D-L
             datum guards. A fixture supplied without its family's exact
             declaration is a located error, never a silently-empty table. *)
          let* () =
            match reward_credential, registry.reward_pubkey_credential,
                  registry.reward_script_credential
            with
            | None, _, _ -> Ok ()
            | Some _, Some _, _ | Some _, _, Some _ -> Ok ()
            | Some _, None, None ->
                error "CLOG-E2690" (declaration_span checked_program)
                  "provided reward credential fixture has no exact \
                   reward_pubkey_credential / reward_script_credential \
                   declaration"
          in
          let* () =
            match withdrawals, registry.pubkey_withdrawal,
                  registry.script_withdrawal, registry.withdrawal_count
            with
            | None, _, _, _ -> Ok ()
            | ( Some _, Some _, _, _
              | Some _, _, Some _, _
              | Some _, _, _, Some _ ) ->
                Ok ()
            | Some _, None, None, None ->
                error "CLOG-E2691" (declaration_span checked_program)
                  "provided withdrawals fixture has no exact \
                   tx_pubkey_withdrawal / tx_script_withdrawal / \
                   withdrawal_count declaration"
          in
          let* planner =
            match
              Planner.plan
                ~computed_relations:(computed_relation_names checked_program)
                ~bounds checked_program
            with
            | Ok planner -> Ok planner
            | Error planner_error -> Error (convert_planner_error planner_error)
          in
          let* signatory_plan =
            planner_predicate planner Tx_signatory registry.signatory.declaration.span
          in
          let* signatories =
            materialize_signatories ~span:registry.signatory.declaration.span
              ~finite_bound:signatory_plan.finite_bound signatories
          in
          let* validity_plan =
            match registry.validity_lower with
            | Some declaration ->
                planner_predicate planner Tx_validity_lower declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_validity_lower;
                           determinism = Checked.Semidet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* validity_end_plan =
            match registry.validity_end with
            | Some declaration ->
                planner_predicate planner Tx_validity_end declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_validity_end;
                           determinism = Checked.Semidet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          (* The strict fence carries no materialized table, so it needs no
             planner finite_bound here; its exact reserved declaration shape
             was certified by validate_registry above. *)
          let* () =
            match registry.validity_strict_before with
            | Some declaration ->
                let* _plan =
                  planner_predicate planner Tx_validity_strict_before
                    declaration.declaration.span
                in
                Ok ()
            | None -> Ok ()
          in
          let* output_plan =
            match registry.output with
            | Some declaration -> planner_predicate planner Tx_output declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_output;
                           determinism = Checked.Nondet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* redeemer_int_plan =
            match registry.redeemer_int with
            | Some declaration ->
                planner_predicate planner Tx_redeemer_int declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_redeemer_int;
                           determinism = Checked.Semidet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* output_value_plan =
            match registry.output_value with
            | Some declaration ->
                planner_predicate planner Tx_output_value declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_output_value;
                           determinism = Checked.Nondet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* output_lovelace_plan =
            match registry.output_lovelace with
            | Some declaration ->
                planner_predicate planner Tx_output_lovelace declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_output_lovelace;
                           determinism = Checked.Nondet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* input_value_plan =
            match registry.input_value with
            | Some declaration ->
                planner_predicate planner Tx_input_value declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_input_value;
                           determinism = Checked.Nondet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* mint_plan =
            match registry.mint with
            | Some declaration ->
                planner_predicate planner Tx_mint declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_mint;
                           determinism = Checked.Nondet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          (* I-L: planner plans for the own-script identity relations; the
             stubs mirror the V-L fallback shape for undeclared relations
             (zero bound, no rows can be admitted against them). *)
          let* own_script_hash_plan =
            match registry.own_script_hash with
            | Some declaration ->
                planner_predicate planner Own_script_hash declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Own_script_hash;
                           determinism = Checked.Semidet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* output_at_script_plan =
            match registry.output_at_script with
            | Some declaration ->
                planner_predicate planner Tx_output_at_script declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_output_at_script;
                           determinism = Checked.Nondet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* output_lovelace_at_script_plan =
            match registry.output_lovelace_at_script with
            | Some declaration ->
                planner_predicate planner Tx_output_lovelace_at_script
                  declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_output_lovelace_at_script;
                           determinism = Checked.Nondet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* output_value_at_script_plan =
            match registry.output_value_at_script with
            | Some declaration ->
                planner_predicate planner Tx_output_value_at_script
                  declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_output_value_at_script;
                           determinism = Checked.Nondet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* input_value_at_script_plan =
            match registry.input_value_at_script with
            | Some declaration ->
                planner_predicate planner Tx_input_value_at_script
                  declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_input_value_at_script;
                           determinism = Checked.Nondet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* output_datum_plan =
            match registry.output_datum with
            | Some declaration ->
                planner_predicate planner Tx_output_datum declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_output_datum;
                           determinism = Checked.Nondet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* output_datum_integer_plan =
            match registry.output_datum_integer with
            | Some declaration ->
                planner_predicate planner Tx_output_datum_integer
                  declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_output_datum_integer;
                           determinism = Checked.Semidet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          let* output_datum_bytes_plan =
            match registry.output_datum_bytes with
            | Some declaration ->
                planner_predicate planner Tx_output_datum_bytes
                  declaration.declaration.span
            | None -> Ok { Planner.name = relation_name Tx_output_datum_bytes;
                           determinism = Checked.Semidet; multiplicity = Checked.Set;
                           source_occurrence_count = Z.zero; admitted_count = Z.zero;
                           scc_id = 0; stratum = 0; finite_bound = Z.zero;
                           recursion = Planner.Acyclic;
                           declaration_span = registry.signatory.declaration.span }
          in
          (* XR: planner plans for the rewarding purpose boundary; the stubs
             mirror the I-L fallback shape for undeclared relations (zero
             bound, no rows can be admitted against them). *)
          let* reward_pubkey_credential_plan =
            match registry.reward_pubkey_credential with
            | Some declaration ->
                planner_predicate planner Reward_pubkey_credential
                  declaration.declaration.span
            | None ->
                Ok
                  {
                    Planner.name = relation_name Reward_pubkey_credential;
                    determinism = Checked.Semidet;
                    multiplicity = Checked.Set;
                    source_occurrence_count = Z.zero;
                    admitted_count = Z.zero;
                    scc_id = 0;
                    stratum = 0;
                    finite_bound = Z.zero;
                    recursion = Planner.Acyclic;
                    declaration_span = registry.signatory.declaration.span;
                  }
          in
          let* reward_script_credential_plan =
            match registry.reward_script_credential with
            | Some declaration ->
                planner_predicate planner Reward_script_credential
                  declaration.declaration.span
            | None ->
                Ok
                  {
                    Planner.name = relation_name Reward_script_credential;
                    determinism = Checked.Semidet;
                    multiplicity = Checked.Set;
                    source_occurrence_count = Z.zero;
                    admitted_count = Z.zero;
                    scc_id = 0;
                    stratum = 0;
                    finite_bound = Z.zero;
                    recursion = Planner.Acyclic;
                    declaration_span = registry.signatory.declaration.span;
                  }
          in
          let* pubkey_withdrawal_plan =
            match registry.pubkey_withdrawal with
            | Some declaration ->
                planner_predicate planner Tx_pubkey_withdrawal
                  declaration.declaration.span
            | None ->
                Ok
                  {
                    Planner.name = relation_name Tx_pubkey_withdrawal;
                    determinism = Checked.Semidet;
                    multiplicity = Checked.Set;
                    source_occurrence_count = Z.zero;
                    admitted_count = Z.zero;
                    scc_id = 0;
                    stratum = 0;
                    finite_bound = Z.zero;
                    recursion = Planner.Acyclic;
                    declaration_span = registry.signatory.declaration.span;
                  }
          in
          let* script_withdrawal_plan =
            match registry.script_withdrawal with
            | Some declaration ->
                planner_predicate planner Tx_script_withdrawal
                  declaration.declaration.span
            | None ->
                Ok
                  {
                    Planner.name = relation_name Tx_script_withdrawal;
                    determinism = Checked.Semidet;
                    multiplicity = Checked.Set;
                    source_occurrence_count = Z.zero;
                    admitted_count = Z.zero;
                    scc_id = 0;
                    stratum = 0;
                    finite_bound = Z.zero;
                    recursion = Planner.Acyclic;
                    declaration_span = registry.signatory.declaration.span;
                  }
          in
          let* withdrawal_count_plan =
            match registry.withdrawal_count with
            | Some declaration ->
                planner_predicate planner Withdrawal_count
                  declaration.declaration.span
            | None ->
                Ok
                  {
                    Planner.name = relation_name Withdrawal_count;
                    determinism = Checked.Semidet;
                    multiplicity = Checked.Set;
                    source_occurrence_count = Z.zero;
                    admitted_count = Z.zero;
                    scc_id = 0;
                    stratum = 0;
                    finite_bound = Z.zero;
                    recursion = Planner.Acyclic;
                    declaration_span = registry.signatory.declaration.span;
                  }
          in
          (* ML: planner plans for the minting purpose boundary; the stubs
             mirror the XR fallback shape for undeclared relations (zero
             bound, no rows can be admitted against them). *)
          let* mint_policy_id_plan =
            match registry.mint_policy_id with
            | Some declaration ->
                planner_predicate planner Mint_policy_id
                  declaration.declaration.span
            | None ->
                Ok
                  {
                    Planner.name = relation_name Mint_policy_id;
                    determinism = Checked.Semidet;
                    multiplicity = Checked.Set;
                    source_occurrence_count = Z.zero;
                    admitted_count = Z.zero;
                    scc_id = 0;
                    stratum = 0;
                    finite_bound = Z.zero;
                    recursion = Planner.Acyclic;
                    declaration_span = registry.signatory.declaration.span;
                  }
          in
          let* mint_asset_plan =
            match registry.mint_asset with
            | Some declaration ->
                planner_predicate planner Tx_mint_asset
                  declaration.declaration.span
            | None ->
                Ok
                  {
                    Planner.name = relation_name Tx_mint_asset;
                    determinism = Checked.Nondet;
                    multiplicity = Checked.Set;
                    source_occurrence_count = Z.zero;
                    admitted_count = Z.zero;
                    scc_id = 0;
                    stratum = 0;
                    finite_bound = Z.zero;
                    recursion = Planner.Acyclic;
                    declaration_span = registry.signatory.declaration.span;
                  }
          in
          let* mint_asset_count_plan =
            match registry.mint_asset_count with
            | Some declaration ->
                planner_predicate planner Mint_asset_count
                  declaration.declaration.span
            | None ->
                Ok
                  {
                    Planner.name = relation_name Mint_asset_count;
                    determinism = Checked.Semidet;
                    multiplicity = Checked.Set;
                    source_occurrence_count = Z.zero;
                    admitted_count = Z.zero;
                    scc_id = 0;
                    stratum = 0;
                    finite_bound = Z.zero;
                    recursion = Planner.Acyclic;
                    declaration_span = registry.signatory.declaration.span;
                  }
          in
          (* R4MV: the per-policy mint census plan (the ML fallback shape
             for an undeclared relation). *)
          let* mint_policy_asset_count_plan =
            match registry.mint_policy_asset_count with
            | Some declaration ->
                planner_predicate planner Mint_policy_asset_count
                  declaration.declaration.span
            | None ->
                Ok
                  {
                    Planner.name = relation_name Mint_policy_asset_count;
                    determinism = Checked.Semidet;
                    multiplicity = Checked.Set;
                    source_occurrence_count = Z.zero;
                    admitted_count = Z.zero;
                    scc_id = 0;
                    stratum = 0;
                    finite_bound = Z.zero;
                    recursion = Planner.Acyclic;
                    declaration_span = registry.signatory.declaration.span;
                  }
          in
          (* XL: planner plans for the certifying, voting, and proposing
             purpose boundaries; the stubs mirror the ML fallback shape for
             undeclared relations (zero bound, no rows can be admitted
             against them). *)
          let governance_plan kind registry_field =
            match registry_field with
            | Some declaration -> planner_predicate planner kind declaration.declaration.span
            | None ->
                Ok
                  {
                    Planner.name = relation_name kind;
                    determinism = Checked.Semidet;
                    multiplicity = Checked.Set;
                    source_occurrence_count = Z.zero;
                    admitted_count = Z.zero;
                    scc_id = 0;
                    stratum = 0;
                    finite_bound = Z.zero;
                    recursion = Planner.Acyclic;
                    declaration_span = registry.signatory.declaration.span;
                  }
          in
          let* cert_kind_plan =
            governance_plan Cert_kind registry.cert_kind
          in
          let* cert_pubkey_credential_plan =
            governance_plan Cert_pubkey_credential registry.cert_pubkey_credential
          in
          let* cert_script_credential_plan =
            governance_plan Cert_script_credential registry.cert_script_credential
          in
          let* voter_role_plan = governance_plan Voter_role registry.voter_role in
          let* voter_pubkey_credential_plan =
            governance_plan Voter_pubkey_credential registry.voter_pubkey_credential
          in
          let* voter_script_credential_plan =
            governance_plan Voter_script_credential registry.voter_script_credential
          in
          let* proposal_action_plan =
            governance_plan Proposal_action registry.proposal_action
          in
          let* proposal_deposit_plan =
            governance_plan Proposal_deposit registry.proposal_deposit
          in
          let validity_values =
            match validity_lower with
            | None -> []
            | Some value -> [ [ Fact_catalog.Integer value ] ]
          in
          (* T-L: the finite upper bound materializes one closed row "valid
             through u"; an absent (infinite) bound materializes exactly
             zero rows — the view fails, it never reports a sentinel. *)
          let validity_end_values =
            match validity_upper with
            | None -> []
            | Some value -> [ [ Fact_catalog.Integer value ] ]
          in
          let output_values =
            match outputs, registry.output with
            | Some values, Some _ ->
                List.map
                  (fun (payment_key_hash, amount) ->
                    [ value_for payment_key_hash; Fact_catalog.Integer amount ])
                  values
            | _ -> []
          in
          let redeemer_int_values =
            match redeemer_int with
            | None -> []
            | Some value -> [ [ Fact_catalog.Integer value ] ]
          in
          (* tx_output_lovelace shares the tx_output ledger fixture: it is
             the explicitly lovelace-named view of the same outputs. *)
          let output_lovelace_values =
            match outputs, registry.output_lovelace with
            | Some values, Some _ ->
                List.map
                  (fun (payment_key_hash, amount) ->
                    [ value_for payment_key_hash; Fact_catalog.Integer amount ])
                  values
            | _ -> []
          in
          let* output_asset_values =
            asset_fixture_rows Tx_output_value
              (match registry.output_value, output_assets with
               | Some _, Some fixtures -> fixtures
               | _ -> [])
          in
          let* input_asset_values =
            asset_fixture_rows Tx_input_value
              (match registry.input_value, input_assets with
               | Some _, Some fixtures -> fixtures
               | _ -> [])
          in
          let* mint_values =
            mint_fixture_rows ~relation_name:"tx_mint"
              (match registry.mint, mint with
               | Some _, Some fixtures -> fixtures
               | _ -> [])
          in
          (* ML: minting purpose boundary rows. The purpose head carries the
             MINTING ScriptInfo's PolicyId under the minting boundary's
             currency_symbol nominal (canonicalized to the decoded payload,
             the same value a quoted currency_symbol literal decodes to, so
             the keyed mint view joins bytewise); the keyed mint view shares
             the tx_mint ledger fixture; the count view is the transaction
             level row. An absent fixture materializes zero rows — the
             policy fails closed, never a default policy id or count. *)
          let* mint_policy_values =
            match minting_policy, registry.mint_policy_id with
            | Some hex, Some _ ->
                let* () =
                  validate_hex ~span:default_span
                    ~relation_name:"mint_policy_id" ~kind:`Policy_id hex
                in
                let* decoded =
                  match
                    Checked.decode_hex_nominal_literal "currency_symbol" hex
                  with
                  | Ok decoded -> Ok decoded
                  | Error message -> error "CLOG-E2513" default_span message
                in
                Ok
                  [ [ Fact_catalog.Named
                        { type_name = "currency_symbol"; atom = decoded } ]
                  ]
            | _ -> Ok []
          in
          let* mint_asset_values =
            mint_fixture_rows ~relation_name:"tx_mint_asset"
              (match registry.mint_asset, mint with
               | Some _, Some fixtures -> fixtures
               | _ -> [])
          in
          (* User decision 2026-10-24 (DEBT-RC-CLG-MINT-COUNT, register
             CLG-29): the mint map holds each (currency symbol, token name)
             asset at most once, so both the transaction-level count and
             the per-policy census count distinct decoded asset keys of the
             mint fixture itself (independent of which views are declared;
             deduplicated on the canonicalized atoms, never inflated by a
             repeated spelling; the row validation is the shared CLOG-E2513
             width law). One shared helper so the two counts cannot drift
             apart again. *)
          let distinct_mint_asset_keys rows =
            let keys =
              List.map
                (function
                  | [ cs; tn; _ ] -> (cs, tn)
                  | _ ->
                      (* Unreachable: mint_fixture_rows yields well-typed
                         3-tuples only. *)
                      assert false)
                rows
            in
            let rec distinct acc = function
              | [] -> acc
              | key :: rest ->
                  if List.mem key acc then distinct acc rest
                  else distinct (key :: acc) rest
            in
            (* First-occurrence (fixture) order, so the per-policy rows
               keep the order of the earlier row-counting version. *)
            List.rev (distinct [] keys)
          in
          let* mint_asset_count_values =
            match mint, registry.mint_asset_count with
            | Some fixtures, Some _ ->
                let* rows =
                  mint_fixture_rows ~relation_name:"mint_asset_count" fixtures
                in
                Ok
                  [ [ Fact_catalog.Integer
                        (Z.of_int
                           (List.length (distinct_mint_asset_keys rows))) ]
                  ]
            | _ -> Ok []
          in
          (* R4MV: the per-policy mint census rows — one (policy, count)
             row per policy the mint fixture carries, counting that
             policy's distinct token names; a policy absent from the mint
             map has no row (the join fails closed), and an absent mint
             materializes zero rows — never a default count. *)
          let* mint_policy_asset_count_values =
            match mint, registry.mint_policy_asset_count with
            | Some fixtures, Some _ ->
                let* rows =
                  mint_fixture_rows
                    ~relation_name:"mint_policy_asset_count" fixtures
                in
                let keys = distinct_mint_asset_keys rows in
                let policies =
                  List.fold_left
                    (fun acc (cs, _) ->
                       if List.mem cs acc then acc else cs :: acc)
                    [] keys
                in
                Ok
                  (List.map
                     (fun cs ->
                        let count =
                          List.length
                            (List.filter (fun (cs2, _) -> cs2 = cs) keys)
                        in
                        [ cs; Fact_catalog.Integer (Z.of_int count) ])
                     policies)
            | _ -> Ok []
          in
          (* XL: certifying, voting, and proposing purpose-boundary rows. The
             purpose head carries the certificate's kind tag and its
             credential payload (the wrong-kind view materializes zero rows),
             the voter's role tag and its key payload, and the proposal's
             governance-action tag and deposit. An absent fixture
             materializes zero rows — the policy fails closed, never a
             fabricated certificate, voter, or proposal. *)
          let fixture_span_of registry_first registry_second registry_third =
            match registry_first with
            | Some declaration -> declaration.declaration.span
            | None -> (
                match registry_second with
                | Some declaration -> declaration.declaration.span
                | None -> (
                    match registry_third with
                    | Some declaration -> declaration.declaration.span
                    | None -> default_span))
          in
          let* cert_kind_values, cert_pubkey_values, cert_script_values =
            match certifying_cert with
            | None -> Ok ([], [], [])
            | Some fixture ->
                let span =
                  fixture_span_of registry.cert_kind
                    registry.cert_pubkey_credential registry.cert_script_credential
                in
                let* kind, pubkey_row, script_row =
                  certifying_cert_fixture_rows ~span fixture
                in
                let kind_row =
                  match registry.cert_kind with
                  | Some _ -> [ [ Fact_catalog.Integer kind ] ]
                  | None -> []
                in
                let pubkey_rows =
                  match registry.cert_pubkey_credential, pubkey_row with
                  | Some _, Some row -> [ row ]
                  | _ -> []
                in
                let script_rows =
                  match registry.cert_script_credential, script_row with
                  | Some _, Some row -> [ row ]
                  | _ -> []
                in
                Ok (kind_row, pubkey_rows, script_rows)
          in
          let* voter_role_values, voter_pubkey_values, voter_script_values =
            match voter with
            | None -> Ok ([], [], [])
            | Some fixture ->
                let span =
                  fixture_span_of registry.voter_role
                    registry.voter_pubkey_credential
                    registry.voter_script_credential
                in
                let* role, pubkey_row, script_row =
                  voter_fixture_rows ~span fixture
                in
                let role_row =
                  match registry.voter_role with
                  | Some _ -> [ [ Fact_catalog.Integer role ] ]
                  | None -> []
                in
                let pubkey_rows =
                  match registry.voter_pubkey_credential, pubkey_row with
                  | Some _, Some row -> [ row ]
                  | _ -> []
                in
                let script_rows =
                  match registry.voter_script_credential, script_row with
                  | Some _, Some row -> [ row ]
                  | _ -> []
                in
                Ok (role_row, pubkey_rows, script_rows)
          in
          let* proposal_action_values, proposal_deposit_values =
            match proposal_procedure with
            | None -> Ok ([], [])
            | Some fixture ->
                let span =
                  fixture_span_of registry.proposal_action
                    registry.proposal_deposit registry.proposal_deposit
                in
                let* action_row, deposit =
                  proposal_fixture_rows ~span fixture
                in
                let action_rows =
                  match registry.proposal_action with
                  | Some _ -> [ action_row ]
                  | None -> []
                in
                let deposit_rows =
                  match registry.proposal_deposit with
                  | Some _ -> [ [ Fact_catalog.Integer deposit ] ]
                  | None -> []
                in
                Ok (action_rows, deposit_rows)
          in
          (* I-L: own-script identity fixture rows. The own credential is a
             single context-derived row; the at-script output tables share
             the ~outputs_at_script ledger fixture exactly the way
             tx_output_lovelace shares the tx_output ledger fixture. *)
          let* own_script_hash_values =
            match own_script_hash, registry.own_script_hash with
            | Some handle, Some _ ->
                let* value =
                  script_hash_fixture_value ~relation_name:"own_script_hash" handle
                in
                Ok [ [ value ] ]
            | _ -> Ok []
          in
          let* output_at_script_values =
            match outputs_at_script, registry.output_at_script with
            | Some fixtures, Some _ ->
                script_party_fixture_rows Tx_output_at_script fixtures
            | _ -> Ok []
          in
          let* output_lovelace_at_script_values =
            match outputs_at_script, registry.output_lovelace_at_script with
            | Some fixtures, Some _ ->
                script_party_fixture_rows Tx_output_lovelace_at_script fixtures
            | _ -> Ok []
          in
          let* output_asset_at_script_values =
            match output_assets_at_script, registry.output_value_at_script with
            | Some fixtures, Some _ ->
                script_asset_fixture_rows Tx_output_value_at_script fixtures
            | _ -> Ok []
          in
          let* input_asset_at_script_values =
            match input_assets_at_script, registry.input_value_at_script with
            | Some fixtures, Some _ ->
                script_asset_fixture_rows Tx_input_value_at_script fixtures
            | _ -> Ok []
          in
          let* output_datum_tag_values, output_datum_integer_values,
              output_datum_bytes_values =
            datum_fixture_rows
              ~span:
                (* Locate the fixture law at whichever datum-family relation
                   the module declares — the tag enumeration first, then the
                   field reads; the internal default span is unreachable
                   when a datum fixture is supplied (E2512 rejects a datum
                   fixture with none of the three declared). *)
                (match registry.output_datum with
                 | Some declaration -> declaration.declaration.span
                 | None -> (
                     match registry.output_datum_integer with
                     | Some declaration -> declaration.declaration.span
                     | None -> (
                         match registry.output_datum_bytes with
                         | Some declaration -> declaration.declaration.span
                         | None -> default_span)))
              ~outputs (Option.value output_datums ~default:[])
          in
          (* XR: rewarding purpose boundary rows. The purpose head carries
             exactly one credential (the ScriptInfo payload) under the kind
             its view reads; the withdrawals views split the validated map
             rows by kind; the count view is the transaction-level row. An
             absent fixture materializes zero rows — the policy fails
             closed, never a default credential or count. *)
          let* reward_pubkey_values =
            match reward_credential, registry.reward_pubkey_credential with
            | Some (Pubkey_stake pkh), Some _ ->
                let* value =
                  pubkey_hash_fixture_value
                    ~relation_name:"reward_pubkey_credential" pkh
                in
                Ok [ [ value ] ]
            | _ -> Ok []
          in
          let* reward_script_values =
            match reward_credential, registry.reward_script_credential with
            | Some (Script_stake sh), Some _ ->
                let* value =
                  script_hash_fixture_value
                    ~relation_name:"reward_script_credential" sh
                in
                Ok [ [ value ] ]
            | _ -> Ok []
          in
          let* validated_withdrawals, pubkey_withdrawal_values,
              script_withdrawal_values =
            match withdrawals with
            | None -> Ok ([], [], [])
            | Some fixtures ->
                let span =
                  match registry.pubkey_withdrawal with
                  | Some declaration -> declaration.declaration.span
                  | None -> (
                      match registry.script_withdrawal with
                      | Some declaration -> declaration.declaration.span
                      | None -> (
                          match registry.withdrawal_count with
                          | Some declaration -> declaration.declaration.span
                          | None -> default_span))
                in
                withdrawals_fixture_rows ~span fixtures
          in
          let withdrawal_count_values =
            match withdrawals, registry.withdrawal_count with
            | Some _, Some _ ->
                [
                  [
                    Fact_catalog.Integer
                      (Z.of_int (List.length validated_withdrawals));
                  ];
                ]
            | _ -> []
          in
          let* validity_lower =
            match registry.validity_lower with
            | None -> Ok (empty_typed_external_relation Tx_validity_lower Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_validity_lower ~finite_bound:validity_plan.finite_bound
                  validity_values
          in
          let* validity_end =
            match registry.validity_end with
            | None -> Ok (empty_typed_external_relation Tx_validity_end Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_validity_end
                  ~finite_bound:validity_end_plan.finite_bound
                  validity_end_values
          in
          let* outputs =
            match registry.output with
            | None -> Ok (empty_typed_external_relation Tx_output Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_output ~finite_bound:output_plan.finite_bound output_values
          in
          let* redeemer_int =
            match registry.redeemer_int with
            | None -> Ok (empty_typed_external_relation Tx_redeemer_int Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_redeemer_int ~finite_bound:redeemer_int_plan.finite_bound
                  redeemer_int_values
          in
          let* output_assets =
            match registry.output_value with
            | None -> Ok (empty_typed_external_relation Tx_output_value Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_output_value
                  ~finite_bound:output_value_plan.finite_bound output_asset_values
          in
          let* output_lovelace =
            match registry.output_lovelace with
            | None -> Ok (empty_typed_external_relation Tx_output_lovelace Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_output_lovelace
                  ~finite_bound:output_lovelace_plan.finite_bound
                  output_lovelace_values
          in
          let* input_assets =
            match registry.input_value with
            | None -> Ok (empty_typed_external_relation Tx_input_value Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_input_value
                  ~finite_bound:input_value_plan.finite_bound input_asset_values
          in
          let* mint =
            match registry.mint with
            | None -> Ok (empty_typed_external_relation Tx_mint Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_mint ~finite_bound:mint_plan.finite_bound mint_values
          in
          let* own_script_hash =
            match registry.own_script_hash with
            | None -> Ok (empty_typed_external_relation Own_script_hash Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Own_script_hash
                  ~finite_bound:own_script_hash_plan.finite_bound
                  own_script_hash_values
          in
          let* outputs_at_script =
            match registry.output_at_script with
            | None -> Ok (empty_typed_external_relation Tx_output_at_script Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_output_at_script
                  ~finite_bound:output_at_script_plan.finite_bound
                  output_at_script_values
          in
          let* output_lovelace_at_script =
            match registry.output_lovelace_at_script with
            | None ->
                Ok
                  (empty_typed_external_relation Tx_output_lovelace_at_script
                     Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_output_lovelace_at_script
                  ~finite_bound:output_lovelace_at_script_plan.finite_bound
                  output_lovelace_at_script_values
          in
          let* output_assets_at_script =
            match registry.output_value_at_script with
            | None ->
                Ok
                  (empty_typed_external_relation Tx_output_value_at_script
                     Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_output_value_at_script
                  ~finite_bound:output_value_at_script_plan.finite_bound
                  output_asset_at_script_values
          in
          let* input_assets_at_script =
            match registry.input_value_at_script with
            | None ->
                Ok
                  (empty_typed_external_relation Tx_input_value_at_script Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_input_value_at_script
                  ~finite_bound:input_value_at_script_plan.finite_bound
                  input_asset_at_script_values
          in
          let* output_datums =
            match registry.output_datum with
            | None -> Ok (empty_typed_external_relation Tx_output_datum Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_output_datum
                  ~finite_bound:output_datum_plan.finite_bound
                  output_datum_tag_values
          in
          let* output_datum_integers =
            match registry.output_datum_integer with
            | None -> Ok (empty_typed_external_relation Tx_output_datum_integer Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_output_datum_integer
                  ~finite_bound:output_datum_integer_plan.finite_bound
                  output_datum_integer_values
          in
          let* output_datum_bytes =
            match registry.output_datum_bytes with
            | None -> Ok (empty_typed_external_relation Tx_output_datum_bytes Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_output_datum_bytes
                  ~finite_bound:output_datum_bytes_plan.finite_bound
                  output_datum_bytes_values
          in
          let* reward_pubkey_credential =
            match registry.reward_pubkey_credential with
            | None ->
                Ok (empty_typed_external_relation Reward_pubkey_credential Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Reward_pubkey_credential
                  ~finite_bound:reward_pubkey_credential_plan.finite_bound
                  reward_pubkey_values
          in
          let* reward_script_credential =
            match registry.reward_script_credential with
            | None ->
                Ok (empty_typed_external_relation Reward_script_credential Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Reward_script_credential
                  ~finite_bound:reward_script_credential_plan.finite_bound
                  reward_script_values
          in
          let* pubkey_withdrawals =
            match registry.pubkey_withdrawal with
            | None -> Ok (empty_typed_external_relation Tx_pubkey_withdrawal Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_pubkey_withdrawal
                  ~finite_bound:pubkey_withdrawal_plan.finite_bound
                  pubkey_withdrawal_values
          in
          let* script_withdrawals =
            match registry.script_withdrawal with
            | None -> Ok (empty_typed_external_relation Tx_script_withdrawal Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_script_withdrawal
                  ~finite_bound:script_withdrawal_plan.finite_bound
                  script_withdrawal_values
          in
          let* withdrawal_count =
            match registry.withdrawal_count with
            | None -> Ok (empty_typed_external_relation Withdrawal_count Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Withdrawal_count
                  ~finite_bound:withdrawal_count_plan.finite_bound
                  withdrawal_count_values
          in
          let* mint_policy_id =
            match registry.mint_policy_id with
            | None -> Ok (empty_typed_external_relation Mint_policy_id Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Mint_policy_id
                  ~finite_bound:mint_policy_id_plan.finite_bound
                  mint_policy_values
          in
          let* mint_assets =
            match registry.mint_asset with
            | None -> Ok (empty_typed_external_relation Tx_mint_asset Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Tx_mint_asset
                  ~finite_bound:mint_asset_plan.finite_bound
                  mint_asset_values
          in
          let* mint_asset_count =
            match registry.mint_asset_count with
            | None -> Ok (empty_typed_external_relation Mint_asset_count Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Mint_asset_count
                  ~finite_bound:mint_asset_count_plan.finite_bound
                  mint_asset_count_values
          in
          let* mint_policy_assets =
            match registry.mint_policy_asset_count with
            | None ->
                Ok (empty_typed_external_relation Mint_policy_asset_count Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Mint_policy_asset_count
                  ~finite_bound:mint_policy_asset_count_plan.finite_bound
                  mint_policy_asset_count_values
          in
          let* cert_kind =
            match registry.cert_kind with
            | None -> Ok (empty_typed_external_relation Cert_kind Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Cert_kind ~finite_bound:cert_kind_plan.finite_bound
                  cert_kind_values
          in
          let* cert_pubkey_credential =
            match registry.cert_pubkey_credential with
            | None ->
                Ok (empty_typed_external_relation Cert_pubkey_credential Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Cert_pubkey_credential
                  ~finite_bound:cert_pubkey_credential_plan.finite_bound
                  cert_pubkey_values
          in
          let* cert_script_credential =
            match registry.cert_script_credential with
            | None ->
                Ok (empty_typed_external_relation Cert_script_credential Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Cert_script_credential
                  ~finite_bound:cert_script_credential_plan.finite_bound
                  cert_script_values
          in
          let* voter_role =
            match registry.voter_role with
            | None -> Ok (empty_typed_external_relation Voter_role Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Voter_role ~finite_bound:voter_role_plan.finite_bound
                  voter_role_values
          in
          let* voter_pubkey_credential =
            match registry.voter_pubkey_credential with
            | None ->
                Ok (empty_typed_external_relation Voter_pubkey_credential Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Voter_pubkey_credential
                  ~finite_bound:voter_pubkey_credential_plan.finite_bound
                  voter_pubkey_values
          in
          let* voter_script_credential =
            match registry.voter_script_credential with
            | None ->
                Ok (empty_typed_external_relation Voter_script_credential Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Voter_script_credential
                  ~finite_bound:voter_script_credential_plan.finite_bound
                  voter_script_values
          in
          let* proposal_action =
            match registry.proposal_action with
            | None -> Ok (empty_typed_external_relation Proposal_action Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Proposal_action
                  ~finite_bound:proposal_action_plan.finite_bound
                  proposal_action_values
          in
          let* proposal_deposit =
            match registry.proposal_deposit with
            | None -> Ok (empty_typed_external_relation Proposal_deposit Z.zero)
            | Some declaration ->
                materialize_typed ~span:declaration.declaration.span
                  ~kind:Proposal_deposit
                  ~finite_bound:proposal_deposit_plan.finite_bound
                  proposal_deposit_values
          in
          Ok
            {
              checked_program;
              planner;
              configured_bounds = bounds;
              reserved = registry.signatory;
              reserved_relations = registry.all;
              signatories;
              validity_lower;
              validity_upper;
              validity_end;
              outputs;
              redeemer_int;
              output_assets;
              output_lovelace;
              input_assets;
              mint;
              own_script_hash;
              outputs_at_script;
              output_lovelace_at_script;
              output_assets_at_script;
              input_assets_at_script;
              output_datums;
              output_datum_integers;
              output_datum_bytes;
              reward_pubkey_credential;
              reward_script_credential;
              pubkey_withdrawals;
              script_withdrawals;
              withdrawal_count;
              mint_policy_id;
              mint_assets;
              mint_asset_count;
              mint_policy_assets;
              cert_kind;
              cert_pubkey_credential;
              cert_script_credential;
              voter_role;
              voter_pubkey_credential;
              voter_script_credential;
              proposal_action;
              proposal_deposit;
              limitations =
                {
                  tx_signatory_fixture_row_identity = Supported;
                  tx_validity_lower_fixture_row_identity = Supported;
                  validity_end_fixture_row_identity = Supported;
                  validity_strict_before_fence_semantics = Supported;
                  tx_output_fixture_row_identity = Supported;
                  tx_redeemer_int_fixture_row_identity = Supported;
                  enumerated_value_fixture_row_identity = Supported;
                  output_datum_fixture_row_identity = Supported;
                  rewarding_boundary_fixture_row_identity = Supported;
                  minting_boundary_fixture_row_identity = Supported;
                  certifying_boundary_fixture_row_identity = Supported;
                  voting_boundary_fixture_row_identity = Supported;
                  proposing_boundary_fixture_row_identity = Supported;
                  summed_asset_computed_semantics = Supported;
                  own_script_hash_fixture_row_identity = Supported;
                  script_party_enumerated_fixture_row_identity = Supported;
                  (* L97: the shared residual paid-value walk sums every
                     output; this model admits one row per output index,
                     so both count byte-identical outputs. *)
                  tx_output_residual_sum_multiplicity = Supported;
                  duplicate_rule_derivation_analysis = Deferred;
                  script_context_data_decoding = Deferred;
                  rule_query_execution = Deferred;
                  residual_uplc_lowering = Deferred;
                  determinism_solution_validation = Deferred;
                };
            }

let analyze_source ?(filename = "<string>") ~bounds ?(signatories = [])
    ?validity_lower ?validity_upper ?outputs ?redeemer_int ?output_assets ?input_assets ?mint
    ?minting_policy ?own_script_hash ?outputs_at_script ?output_assets_at_script
    ?input_assets_at_script ?output_datums ?reward_credential ?withdrawals
    ?certifying_cert ?voter ?proposal_procedure source =
  match Cardalog_public_private.current () with
  | Some context ->
      analyze_checked_impl ~bounds ~signatories ?validity_lower ?validity_upper ?outputs
        ?redeemer_int ?output_assets ?input_assets ?mint ?minting_policy ?own_script_hash
        ?outputs_at_script ?output_assets_at_script ?input_assets_at_script
        ?output_datums ?reward_credential ?withdrawals ?certifying_cert ?voter
        ?proposal_procedure context.checked
  | None -> (
      match Syntax.parse ~filename source with
      | Error parse_error ->
          error "CLOG-E2100" parse_error.span parse_error.message
      | Ok syntax_program ->
      match source_syntax_defines_reserved syntax_program with
      | Some (span, source_kind, name) ->
          error "CLOG-E2508" span
            (Printf.sprintf "%s cannot define reserved relation `%s`" source_kind
               name)
      | None ->
          let* checked_program =
            match Checked.check_declarative_program syntax_program with
            | Ok checked_program -> Ok checked_program
            | Error checked_error ->
                error checked_error.code checked_error.span checked_error.message
          in
          analyze_checked_impl ~bounds ~signatories ?validity_lower ?validity_upper ?outputs
            ?redeemer_int ?output_assets ?input_assets ?mint ?minting_policy ?own_script_hash
            ?outputs_at_script ?output_assets_at_script ?input_assets_at_script
            ?output_datums ?reward_credential ?withdrawals ?certifying_cert ?voter
            ?proposal_procedure checked_program)

let ordered_raw ~span ~name ~source_occurrence_count entries =
  let entries = List.sort (fun (left, _) (right, _) -> Z.compare left right) entries in
  let rec loop expected acc = function
    | [] ->
        if Z.equal expected source_occurrence_count then Ok (List.rev acc)
        else
          error "CLOG-E2619" span
            (Printf.sprintf "%s raw origin count is inconsistent" name)
    | (index, value) :: rest when Z.equal index expected ->
        loop (Z.add expected Z.one) (value :: acc) rest
    | (index, _) :: _ ->
        error "CLOG-E2619" span
          (Printf.sprintf
             "%s raw origins are not an exact zero-based sequence at index %s"
             name (Z.to_string index))
  in
  loop Z.zero [] entries

let raw_count entries =
  List.fold_left (fun count _ -> Z.add count Z.one) Z.zero entries

let validate_raw_bound ~span ~name ~finite_bound entries =
  let count = raw_count entries in
  if Z.compare count finite_bound > 0 then
    error "CLOG-E2618" span
      (Printf.sprintf "%s raw occurrence count %s exceeds finite bound %s"
         name (Z.to_string count) (Z.to_string finite_bound))
  else Ok ()

let typed_tuple_matches kind = function
  | [ Fact_catalog.Integer _ ] when kind = Tx_validity_lower -> true
  | [ Fact_catalog.Integer _ ] when kind = Tx_validity_end -> true
  | [ Fact_catalog.Integer _ ] when kind = Tx_redeemer_int -> true
  | [ Fact_catalog.Named { type_name; _ }; Fact_catalog.Integer _ ]
    when kind = Tx_output || kind = Tx_output_lovelace ->
      String.equal type_name "payment_key_hash"
  | [ Fact_catalog.Named { type_name = pkh; _ };
      Fact_catalog.Named { type_name = cs; _ };
      Fact_catalog.Named { type_name = tn; _ };
      Fact_catalog.Integer _ ]
    when kind = Tx_output_value || kind = Tx_input_value ->
      String.equal pkh "payment_key_hash"
      && String.equal cs "currency_symbol"
      && String.equal tn "token_name"
  | [ Fact_catalog.Named { type_name = cs; _ };
      Fact_catalog.Named { type_name = tn; _ };
      Fact_catalog.Integer _ ]
    when kind = Tx_mint ->
      String.equal cs "currency_symbol" && String.equal tn "token_name"
  (* I-L: the own-script identity relations key rows by the 28-byte
     script_hash credential payload. *)
  | [ Fact_catalog.Named { type_name; _ } ] when kind = Own_script_hash ->
      String.equal type_name "script_hash"
  | [ Fact_catalog.Named { type_name; _ }; Fact_catalog.Integer _ ]
    when kind = Tx_output_at_script || kind = Tx_output_lovelace_at_script ->
      String.equal type_name "script_hash"
  | [ Fact_catalog.Named { type_name = sh; _ };
      Fact_catalog.Named { type_name = cs; _ };
      Fact_catalog.Named { type_name = tn; _ };
      Fact_catalog.Integer _ ]
    when kind = Tx_output_value_at_script || kind = Tx_input_value_at_script ->
      String.equal sh "script_hash"
      && String.equal cs "currency_symbol"
      && String.equal tn "token_name"
  | [ Fact_catalog.Named { type_name; _ }; Fact_catalog.Integer _ ]
    when kind = Tx_output_datum ->
      String.equal type_name "payment_key_hash"
  | [ Fact_catalog.Named { type_name; _ }; Fact_catalog.Integer _;
      Fact_catalog.Integer _; Fact_catalog.Integer _ ]
    when kind = Tx_output_datum_integer ->
      String.equal type_name "payment_key_hash"
  | [ Fact_catalog.Named { type_name; _ }; Fact_catalog.Integer _;
      Fact_catalog.Integer _; Fact_catalog.String _ ]
    when kind = Tx_output_datum_bytes ->
      String.equal type_name "payment_key_hash"
  (* XR: the rewarding purpose boundary rows. The purpose head carries the
     single stake credential under its kind's nominal; the withdrawals
     probes key the decoded credential payload and carry the lovelace
     amount; the count view is the transaction-level integer. *)
  | [ Fact_catalog.Named { type_name; _ } ]
    when kind = Reward_pubkey_credential ->
      String.equal type_name "payment_key_hash"
  | [ Fact_catalog.Named { type_name; _ } ]
    when kind = Reward_script_credential ->
      String.equal type_name "script_hash"
  | [ Fact_catalog.Named { type_name; _ }; Fact_catalog.Integer _ ]
    when kind = Tx_pubkey_withdrawal ->
      String.equal type_name "payment_key_hash"
  | [ Fact_catalog.Named { type_name; _ }; Fact_catalog.Integer _ ]
    when kind = Tx_script_withdrawal ->
      String.equal type_name "script_hash"
  | [ Fact_catalog.Integer _ ] when kind = Withdrawal_count -> true
  (* ML: the minting purpose boundary rows. The purpose head carries the
     PolicyId under the currency_symbol nominal; the keyed mint view keys
     the decoded policy payload and carries the minted asset's name and
     quantity; the count view is the transaction-level integer. *)
  | [ Fact_catalog.Named { type_name; _ } ] when kind = Mint_policy_id ->
      String.equal type_name "currency_symbol"
  | [ Fact_catalog.Named { type_name = cs; _ };
      Fact_catalog.Named { type_name = tn; _ };
      Fact_catalog.Integer _ ] when kind = Tx_mint_asset ->
      String.equal cs "currency_symbol" && String.equal tn "token_name"
  | [ Fact_catalog.Integer _ ] when kind = Mint_asset_count -> true
  (* XL: the certifying, voting, and proposing purpose-boundary rows. The
     kind/role/action/deposit views carry the transaction-level integer; the
     credential views carry the decoded 28-byte payload under their kind's
     nominal. *)
  | [ Fact_catalog.Integer _ ] when kind = Cert_kind -> true
  | [ Fact_catalog.Named { type_name; _ } ] when kind = Cert_pubkey_credential ->
      String.equal type_name "payment_key_hash"
  | [ Fact_catalog.Named { type_name; _ } ] when kind = Cert_script_credential ->
      String.equal type_name "script_hash"
  | [ Fact_catalog.Integer _ ] when kind = Voter_role -> true
  | [ Fact_catalog.Named { type_name; _ } ] when kind = Voter_pubkey_credential ->
      String.equal type_name "payment_key_hash"
  | [ Fact_catalog.Named { type_name; _ } ] when kind = Voter_script_credential ->
      String.equal type_name "script_hash"
  | [ Fact_catalog.Integer _ ] when kind = Proposal_action -> true
  | [ Fact_catalog.Integer _ ] when kind = Proposal_deposit -> true
  | _ -> false

let validate_external_tables analysis =
  let span = declaration_span analysis.checked_program in
  let* registry = validate_registry analysis.checked_program in
  let* () =
    let valid_origin (origin : external_origin) = origin.relation = Tx_signatory in
    if List.for_all (fun (row : external_row) -> valid_origin row.origin)
         analysis.signatories.rows
       && List.for_all
            (fun (duplicate : external_duplicate) -> valid_origin duplicate.origin)
            analysis.signatories.duplicates
    then Ok ()
    else
      error "CLOG-E2619" registry.signatory.declaration.span
        "tx_signatory external provenance has the wrong relation tag"
  in
  let* () =
    if analysis.reserved = registry.signatory
       && analysis.reserved_relations = registry.all
    then Ok ()
    else
      error "CLOG-E2619" span
        "reserved-relation registry does not match checked declarations"
  in
  let* signatory_plan =
    planner_predicate analysis.planner Tx_signatory
      registry.signatory.declaration.span
  in
  let signatory_entries =
    List.map
      (fun (row : external_row) ->
        row.origin.fixture_index, row.origin.opaque_value)
      analysis.signatories.rows
    @ List.map
        (fun (duplicate : external_duplicate) ->
          duplicate.origin.fixture_index, duplicate.origin.opaque_value)
        analysis.signatories.duplicates
  in
  let* () =
    validate_raw_bound ~span:registry.signatory.declaration.span
      ~name:"tx_signatory" ~finite_bound:signatory_plan.finite_bound
      signatory_entries
  in
  let* signatory_raw =
    ordered_raw ~span:registry.signatory.declaration.span ~name:"tx_signatory"
      ~source_occurrence_count:analysis.signatories.source_occurrence_count
      signatory_entries
  in
  let* expected_signatories =
    materialize_signatories ~span:registry.signatory.declaration.span
      ~finite_bound:signatory_plan.finite_bound signatory_raw
  in
  let* () =
    if
      List.exists
        (fun (row : external_row) ->
          match row.value with
          | Fact_catalog.Named { type_name; _ } ->
              not (String.equal type_name "payment_key_hash")
          | Fact_catalog.Integer _ | Fact_catalog.String _ -> true)
        analysis.signatories.rows
    then
      error "CLOG-E2610" registry.signatory.declaration.span
        "tx_signatory external row has the wrong tagged type"
    else if analysis.signatories = expected_signatories then Ok ()
    else
      error "CLOG-E2619" registry.signatory.declaration.span
        "tx_signatory table is not the exact materialization of its raw origins"
  in
  let validate_typed kind reserved table =
    match reserved with
    | None ->
        if table = empty_typed_external_relation kind Z.zero then Ok ()
        else
          error "CLOG-E2619" span
            (Printf.sprintf "undeclared %s table is not exactly empty"
               (relation_name kind))
    | Some reserved ->
        let* plan = planner_predicate analysis.planner kind reserved.declaration.span in
        let* () =
          if table.kind = kind then Ok ()
          else
            error "CLOG-E2619" reserved.declaration.span
              (Printf.sprintf "%s table has the wrong relation tag" (relation_name kind))
        in
        let entries =
          List.map
            (fun (row : typed_external_row) ->
              row.origin.fixture_index, row.origin.fixture_values)
            table.rows
          @ List.map
              (fun (duplicate : typed_external_duplicate) ->
                duplicate.origin.fixture_index, duplicate.origin.fixture_values)
              table.duplicates
        in
        let* () =
          validate_raw_bound ~span:reserved.declaration.span
            ~name:(relation_name kind) ~finite_bound:plan.finite_bound entries
        in
        let* raw =
          ordered_raw ~span:reserved.declaration.span ~name:(relation_name kind)
            ~source_occurrence_count:table.source_occurrence_count entries
        in
        let rec validate_types = function
          | [] -> Ok ()
          | values :: rest ->
              if typed_tuple_matches kind values then validate_types rest
              else
                error "CLOG-E2610" reserved.declaration.span
                  (Printf.sprintf "%s raw fixture tuple has the wrong tagged type"
                     (relation_name kind))
        in
        let* () =
          let rec validate_origins = function
            | [] -> Ok ()
            | (relation, _) :: rest when relation = kind -> validate_origins rest
            | _ :: _ ->
                error "CLOG-E2619" reserved.declaration.span
                  (Printf.sprintf "%s raw fixture origin has the wrong relation tag"
                     (relation_name kind))
          in
          let origins =
            List.map
              (fun (row : typed_external_row) -> row.origin.relation, row.values)
              table.rows
            @ List.map
                (fun (duplicate : typed_external_duplicate) ->
                  duplicate.origin.relation, duplicate.origin.fixture_values)
                table.duplicates
          in
          validate_origins origins
        in
        let* () = validate_types raw in
        let* () =
          validate_types
            (List.map (fun (row : typed_external_row) -> row.values) table.rows)
        in
        let* expected =
          materialize_typed ~span:reserved.declaration.span ~kind
            ~finite_bound:plan.finite_bound raw
        in
        if table = expected then Ok ()
        else
          error "CLOG-E2619" reserved.declaration.span
            (Printf.sprintf
               "%s table is not the exact materialization of its raw origins%s"
               (relation_name kind)
               (if admits_ledger_rows kind then " (one row per output index)"
                else " (Set rows)"))
  in
  let* () =
    validate_typed Tx_validity_lower registry.validity_lower
      analysis.validity_lower
  in
  (* T-L: the finite upper-bound view re-materializes from its raw origins
     the same way; the fence carries no table (its [validity_upper] capture
     is checked at analyze admission above). *)
  let* () =
    validate_typed Tx_validity_end registry.validity_end analysis.validity_end
  in
  let* () = validate_typed Tx_output registry.output analysis.outputs in
  let* () =
    validate_typed Tx_redeemer_int registry.redeemer_int analysis.redeemer_int
  in
  let* () =
    validate_typed Tx_output_value registry.output_value analysis.output_assets
  in
  let* () =
    validate_typed Tx_output_lovelace registry.output_lovelace
      analysis.output_lovelace
  in
  let* () =
    validate_typed Tx_input_value registry.input_value analysis.input_assets
  in
  let* () = validate_typed Tx_mint registry.mint analysis.mint in
  (* I-L: the own-script identity tables re-verify under the same fail-closed
     raw-origin replay as every other typed external table. *)
  let* () =
    validate_typed Own_script_hash registry.own_script_hash
      analysis.own_script_hash
  in
  let* () =
    validate_typed Tx_output_at_script registry.output_at_script
      analysis.outputs_at_script
  in
  let* () =
    validate_typed Tx_output_lovelace_at_script registry.output_lovelace_at_script
      analysis.output_lovelace_at_script
  in
  let* () =
    validate_typed Tx_output_value_at_script registry.output_value_at_script
      analysis.output_assets_at_script
  in
  let* () =
    validate_typed Tx_input_value_at_script registry.input_value_at_script
      analysis.input_assets_at_script
  in
  let* () =
    validate_typed Tx_output_datum registry.output_datum analysis.output_datums
  in
  let* () =
    validate_typed Tx_output_datum_integer registry.output_datum_integer
      analysis.output_datum_integers
  in
  let* () =
    validate_typed Tx_output_datum_bytes registry.output_datum_bytes
      analysis.output_datum_bytes
  in
  (* XR: the rewarding purpose boundary tables re-verify under the same
     fail-closed raw-origin replay as every other typed external table. *)
  let* () =
    validate_typed Reward_pubkey_credential registry.reward_pubkey_credential
      analysis.reward_pubkey_credential
  in
  let* () =
    validate_typed Reward_script_credential registry.reward_script_credential
      analysis.reward_script_credential
  in
  let* () =
    validate_typed Tx_pubkey_withdrawal registry.pubkey_withdrawal
      analysis.pubkey_withdrawals
  in
  let* () =
    validate_typed Tx_script_withdrawal registry.script_withdrawal
      analysis.script_withdrawals
  in
  let* () =
    validate_typed Withdrawal_count registry.withdrawal_count
      analysis.withdrawal_count
  in
  (* ML: the minting purpose boundary tables re-verify under the same
     fail-closed raw-origin replay as every other typed external table. *)
  let* () =
    validate_typed Mint_policy_id registry.mint_policy_id
      analysis.mint_policy_id
  in
  let* () =
    validate_typed Tx_mint_asset registry.mint_asset analysis.mint_assets
  in
  let* () =
    validate_typed Mint_asset_count registry.mint_asset_count
      analysis.mint_asset_count
  in
  (* XL: the certifying, voting, and proposing purpose-boundary tables
     re-verify under the same fail-closed raw-origin replay as every other
     typed external table. *)
  let* () = validate_typed Cert_kind registry.cert_kind analysis.cert_kind in
  let* () =
    validate_typed Cert_pubkey_credential registry.cert_pubkey_credential
      analysis.cert_pubkey_credential
  in
  let* () =
    validate_typed Cert_script_credential registry.cert_script_credential
      analysis.cert_script_credential
  in
  let* () =
    validate_typed Voter_role registry.voter_role analysis.voter_role
  in
  let* () =
    validate_typed Voter_pubkey_credential registry.voter_pubkey_credential
      analysis.voter_pubkey_credential
  in
  let* () =
    validate_typed Voter_script_credential registry.voter_script_credential
      analysis.voter_script_credential
  in
  let* () =
    validate_typed Proposal_action registry.proposal_action
      analysis.proposal_action
  in
  let* () =
    validate_typed Proposal_deposit registry.proposal_deposit
      analysis.proposal_deposit
  in
  (* V-L: the mint field is an on-chain map keyed by (currency symbol,
     token name); a fixture carrying the same key twice with different
     quantities is malformed value structure and fails closed. *)
  let* () =
    match registry.mint with
    | None -> Ok ()
    | Some reserved -> (
        let rec find_duplicate seen = function
          | [] -> Ok ()
          | (row : typed_external_row) :: rest -> (
              (* validate_typed above admitted only well-typed 3-tuples. *)
              match row.values with
              | [ cs; tn; _ ] -> (
                  let key = (cs, tn) in
                  match
                    List.find_opt (fun (seen_key, _) -> seen_key = key) seen
                  with
                  | Some (_, retained_row_id) ->
                      error "CLOG-E2588" reserved.declaration.span
                        (Printf.sprintf
                           "tx_mint fixture repeats asset key %s (retained row %s)"
                           (Fact_catalog.string_of_tuple [ cs; tn ])
                           retained_row_id)
                  | None ->
                      find_duplicate ((key, row.id) :: seen) rest)
              | _ ->
                  (* Unreachable after validate_typed (well-typed 3-tuples
                     only); carries its own code from this lane's open
                     E2586..E2588 block so E2619 keeps meaning the
                     aggregate-certified-subset rejection. *)
                  error "CLOG-E2589" reserved.declaration.span
                    "tx_mint table row lost its validated tuple shape")
        in
        find_duplicate [] analysis.mint.rows)
  in
  Ok ()

let status_name = function Supported -> "Supported" | Deferred -> "Deferred"

let typed_explain kind declared (relation : typed_external_relation) =
  let finite_bound = if declared then Z.to_string relation.finite_bound else "unavailable" in
  let header =
    Printf.sprintf
      "external ledger-origin fixture relation %s declared=%b finite_bound=%s source_occurrences=%s admitted=%s"
      (relation_name kind) declared finite_bound
      (Z.to_string relation.source_occurrence_count)
      (Z.to_string relation.admitted_count)
  in
  let rows =
    List.map
      (fun (row : typed_external_row) ->
        Printf.sprintf
          "external ledger-origin fixture row relation=%s id=%s fixture_index=%s value=%s"
          (relation_name kind) row.id (Z.to_string row.origin.fixture_index)
          (Fact_catalog.string_of_tuple row.values))
      relation.rows
  in
  let duplicates =
    List.map
      (fun (duplicate : typed_external_duplicate) ->
        Printf.sprintf
          "external ledger-origin duplicate relation=%s fixture_index=%s value=%s retained=%s"
          (relation_name kind) (Z.to_string duplicate.origin.fixture_index)
          (Fact_catalog.string_of_tuple duplicate.origin.fixture_values)
          duplicate.retained_row_id)
      relation.duplicates
  in
  header :: rows @ duplicates

let explain relation =
  let planner = Planner.explain relation.planner in
  let signatory = relation.signatories in
  let signatory_rows =
    List.map
      (fun (row : external_row) ->
        Printf.sprintf
          "external ledger-origin fixture row relation=tx_signatory id=%s index=%s value=%s"
          row.id (Z.to_string row.origin.fixture_index)
          (Fact_catalog.string_of_value row.value))
      signatory.rows
  in
  let signatory_duplicates =
    List.map
      (fun (duplicate : external_duplicate) ->
        Printf.sprintf
          "external ledger-origin duplicate relation=tx_signatory index=%s value=%s retained=%s"
          (Z.to_string duplicate.origin.fixture_index)
          (Fact_catalog.string_of_value (value_for duplicate.origin.opaque_value))
          duplicate.retained_row_id)
      signatory.duplicates
  in
  String.concat "\n"
    ([ planner;
       "Cardano relations C4g";
       "source Fact_catalog: reserved relations remain source-only; external rows are not forged facts";
       Printf.sprintf
         "external ledger-origin fixture relation tx_signatory bound=%s source_occurrences=%s admitted=%s"
         (Z.to_string signatory.finite_bound)
         (Z.to_string signatory.source_occurrence_count)
         (Z.to_string signatory.admitted_count);
       "fixture-row identity Supported for typed extensional fixtures";
       "live ScriptContext decoding Deferred";
       "rule execution Deferred";
       "query execution Deferred";
       "CLI/query support Deferred";
       "Sum aggregation Deferred";
       "cost accounting Deferred";
       "validator decision Deferred";
       "residual/UPLC lowering Deferred";
       "determinism/solution validation Deferred";
       "duplicate rule derivation analysis Deferred";
       "bag and det remain declaration metadata; no semantic overclaim";
       "broad Planner ledger/stable identity unchanged/deferred";
       Printf.sprintf "limitation tx_signatory_fixture_row_identity=%s"
         (status_name relation.limitations.tx_signatory_fixture_row_identity);
       Printf.sprintf "limitation tx_validity_lower_fixture_row_identity=%s"
         (status_name relation.limitations.tx_validity_lower_fixture_row_identity);
       Printf.sprintf "limitation validity_end_fixture_row_identity=%s \
                       (finite upper bound u materializes the single closed \
                        row 'valid through u'; an infinite or absent upper \
                        bound materializes exactly zero rows — no sentinel)"
         (status_name relation.limitations.validity_end_fixture_row_identity);
       Printf.sprintf "limitation validity_strict_before_fence_semantics=%s \
                       (computed semidet fence: finite upper u accepts ground \
                        bound t exactly when u < t; an infinite or absent \
                        upper bound accepts nothing — fail-closed)"
         (status_name relation.limitations.validity_strict_before_fence_semantics);
       Printf.sprintf "limitation tx_output_fixture_row_identity=%s"
         (status_name relation.limitations.tx_output_fixture_row_identity);
       Printf.sprintf "limitation tx_output_residual_sum_multiplicity=%s \
                       (model admits one row per output index and sums every \
                       output; the shared residual paid-value walk sums every \
                       output the same way)"
         (status_name relation.limitations.tx_output_residual_sum_multiplicity);
       Printf.sprintf "limitation tx_redeemer_int_fixture_row_identity=%s"
         (status_name relation.limitations.tx_redeemer_int_fixture_row_identity);
       Printf.sprintf "limitation enumerated_value_fixture_row_identity=%s \
                       (tx_output_value, tx_output_lovelace, tx_input_value, \
                       tx_mint share the typed Set fixture semantics)"
         (status_name relation.limitations.enumerated_value_fixture_row_identity);
       Printf.sprintf "limitation summed_asset_computed_semantics=%s \
                       (sum_output_asset/sum_input_asset derive exactly one \
                       det solution per ground key by summing their \
                       enumeration table; absent assets total zero)"
         (status_name relation.limitations.summed_asset_computed_semantics);
       Printf.sprintf "limitation own_script_hash_fixture_row_identity=%s \
                       (own_script_hash materializes the single \
                       context-derived script credential row; identity is \
                       never a literal or a label hash)"
         (status_name relation.limitations.own_script_hash_fixture_row_identity);
       Printf.sprintf "limitation script_party_enumerated_fixture_row_identity=%s \
                       (the *_at_script relations key rows by the decoded \
                       28-byte script_hash payload, so quoted typed \
                       credential constants join bytewise)"
         (status_name
            relation.limitations.script_party_enumerated_fixture_row_identity);
       Printf.sprintf "limitation output_datum_fixture_row_identity=%s \
                       (tx_output_datum materializes one (party, tag) row per \
                       datum; tx_output_datum_integer/tx_output_datum_bytes \
                       materialize one row per typed field; a read demanding \
                       a datum shape the output does not carry has no row and \
                       fails the policy closed at the read)"
         (status_name relation.limitations.output_datum_fixture_row_identity);
       Printf.sprintf "limitation rewarding_boundary_fixture_row_identity=%s \
                       (reward_pubkey_credential/reward_script_credential \
                       read the REWARDING ScriptInfo's stake credential from \
                       the context fixture only — one row for the \
                       credential's kind, zero rows for the other kind or a \
                       non-rewarding context, never a fabricated identity; \
                       the keyed withdrawal probes materialize the decoded \
                       withdrawals rows; withdrawal_count materializes one \
                       row for a supplied withdrawals fixture and zero rows \
                       when the fixture is absent — no default count)"
         (status_name relation.limitations.rewarding_boundary_fixture_row_identity);
       Printf.sprintf "limitation minting_boundary_fixture_row_identity=%s \
                       (mint_policy_id reads the MINTING ScriptInfo's PolicyId \
                       from the context fixture only — one row for a minting \
                       context, zero rows for a non-minting or absent context, \
                       never a fabricated policy id; the keyed mint view \
                       tx_mint_asset materializes the transaction's mint rows \
                       under a ground policy; mint_asset_count materializes one \
                       row for a supplied mint fixture (the distinct asset map \
                       size) and zero rows when the fixture is absent — no \
                       default count)"
         (status_name relation.limitations.minting_boundary_fixture_row_identity);
       Printf.sprintf "limitation certifying_boundary_fixture_row_identity=%s \
                       (cert_kind/cert_pubkey_credential/\
                        cert_script_credential read the CERTIFYING ScriptInfo's \
                        TxCert from the context fixture only — the kind tag and \
                        the credential payload; one row for a certifying context \
                        carrying a matching payload kind, zero rows for the other \
                        kind or a non-certifying context, never a fabricated \
                        certificate)"
         (status_name relation.limitations.certifying_boundary_fixture_row_identity);
       Printf.sprintf "limitation voting_boundary_fixture_row_identity=%s \
                       (voter_role/voter_pubkey_credential/\
                        voter_script_credential read the VOTING ScriptInfo's \
                        Voter from the context fixture only — the role tag and \
                        the key payload; one row for a voting context carrying a \
                        matching payload kind, zero rows for the other kind or a \
                        non-voting context, never a fabricated voter; a \
                        stake-pool voter's payload is the bare pool key hash and \
                        rides the pubkey payload domain)"
         (status_name relation.limitations.voting_boundary_fixture_row_identity);
       Printf.sprintf "limitation proposing_boundary_fixture_row_identity=%s \
                       (proposal_action/proposal_deposit read the PROPOSING \
                        ScriptInfo's ProposalProcedure from the context fixture \
                        only — the governance-action tag and the deposit; one row \
                        for a proposing context, zero rows for a non-proposing \
                        context, never a fabricated proposal)"
         (status_name relation.limitations.proposing_boundary_fixture_row_identity);
       Printf.sprintf "limitation duplicate_rule_derivation_analysis=%s"
         (status_name relation.limitations.duplicate_rule_derivation_analysis);
       Printf.sprintf "limitation script_context_data_decoding=%s"
         (status_name relation.limitations.script_context_data_decoding);
       Printf.sprintf "limitation rule_query_execution=%s"
         (status_name relation.limitations.rule_query_execution);
       Printf.sprintf "limitation residual_uplc_lowering=%s"
         (status_name relation.limitations.residual_uplc_lowering);
       Printf.sprintf "limitation determinism_solution_validation=%s"
         (status_name relation.limitations.determinism_solution_validation) ]
    @ signatory_rows @ signatory_duplicates
    @ typed_explain Tx_validity_lower (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_validity_lower)
           relation.reserved_relations))
        relation.validity_lower
    @ typed_explain Tx_validity_end (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_validity_end)
           relation.reserved_relations))
        relation.validity_end
    @ (if
         List.exists
           (fun (r : reserved_declaration) -> r.kind = Tx_validity_strict_before)
           relation.reserved_relations
       then
         [
           Printf.sprintf
             "computed fence relation tx_validity_strict_before captured \
              upper_bound=%s strictness=u<t infinite_upper_bound=accepts_nothing"
             (match relation.validity_upper with
              | None -> "infinite"
              | Some upper -> Z.to_string upper)
         ]
       else [])
    @ typed_explain Tx_output (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_output)
           relation.reserved_relations))
        relation.outputs
    @ typed_explain Tx_redeemer_int (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_redeemer_int)
           relation.reserved_relations))
        relation.redeemer_int
    @ typed_explain Tx_output_value (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_output_value)
           relation.reserved_relations))
        relation.output_assets
    @ typed_explain Tx_output_lovelace (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_output_lovelace)
           relation.reserved_relations))
        relation.output_lovelace
    @ typed_explain Tx_input_value (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_input_value)
           relation.reserved_relations))
        relation.input_assets
    @ typed_explain Tx_mint (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_mint)
           relation.reserved_relations))
        relation.mint
    @ typed_explain Own_script_hash (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Own_script_hash)
           relation.reserved_relations))
        relation.own_script_hash
    @ typed_explain Tx_output_at_script (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_output_at_script)
           relation.reserved_relations))
        relation.outputs_at_script
    @ typed_explain Tx_output_lovelace_at_script (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) ->
             r.kind = Tx_output_lovelace_at_script)
           relation.reserved_relations))
        relation.output_lovelace_at_script
    @ typed_explain Tx_output_value_at_script (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_output_value_at_script)
           relation.reserved_relations))
        relation.output_assets_at_script
    @ typed_explain Tx_input_value_at_script (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_input_value_at_script)
           relation.reserved_relations))
        relation.input_assets_at_script
    @ typed_explain Tx_output_datum (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_output_datum)
           relation.reserved_relations))
        relation.output_datums
    @ typed_explain Tx_output_datum_integer (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_output_datum_integer)
           relation.reserved_relations))
        relation.output_datum_integers
    @ typed_explain Tx_output_datum_bytes (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_output_datum_bytes)
           relation.reserved_relations))
        relation.output_datum_bytes
    @ typed_explain Reward_pubkey_credential (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Reward_pubkey_credential)
           relation.reserved_relations))
        relation.reward_pubkey_credential
    @ typed_explain Reward_script_credential (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Reward_script_credential)
           relation.reserved_relations))
        relation.reward_script_credential
    @ typed_explain Tx_pubkey_withdrawal (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_pubkey_withdrawal)
           relation.reserved_relations))
        relation.pubkey_withdrawals
    @ typed_explain Tx_script_withdrawal (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_script_withdrawal)
           relation.reserved_relations))
        relation.script_withdrawals
    @ typed_explain Withdrawal_count (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Withdrawal_count)
           relation.reserved_relations))
        relation.withdrawal_count
    @ typed_explain Mint_policy_id (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Mint_policy_id)
           relation.reserved_relations))
        relation.mint_policy_id
    @ typed_explain Tx_mint_asset (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Tx_mint_asset)
           relation.reserved_relations))
        relation.mint_assets
    @ typed_explain Mint_asset_count (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Mint_asset_count)
           relation.reserved_relations))
        relation.mint_asset_count
    @ typed_explain Cert_kind (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Cert_kind)
           relation.reserved_relations))
        relation.cert_kind
    @ typed_explain Cert_pubkey_credential (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Cert_pubkey_credential)
           relation.reserved_relations))
        relation.cert_pubkey_credential
    @ typed_explain Cert_script_credential (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Cert_script_credential)
           relation.reserved_relations))
        relation.cert_script_credential
    @ typed_explain Voter_role (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Voter_role)
           relation.reserved_relations))
        relation.voter_role
    @ typed_explain Voter_pubkey_credential (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Voter_pubkey_credential)
           relation.reserved_relations))
        relation.voter_pubkey_credential
    @ typed_explain Voter_script_credential (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Voter_script_credential)
           relation.reserved_relations))
        relation.voter_script_credential
    @ typed_explain Proposal_action (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Proposal_action)
           relation.reserved_relations))
        relation.proposal_action
    @ typed_explain Proposal_deposit (Option.is_some
        (List.find_opt
           (fun (r : reserved_declaration) -> r.kind = Proposal_deposit)
           relation.reserved_relations))
        relation.proposal_deposit)

let string_of_error = format_error
