(** C4g external relation registry.

    The exact reserved declarations are [tx_signatory],
    [tx_validity_lower], [tx_output], [tx_redeemer_int], the V-L
    (gap-closure 2026-10-03) bounded value relations
    [tx_output_value], [tx_output_lovelace], [tx_input_value], [tx_mint],
    [sum_output_asset], and [sum_input_asset], and — I-L (gap-closure
    2026-10-03) — the own-script identity relations [own_script_hash] and
    the script-party mirrors [tx_output_at_script],
    [tx_output_lovelace_at_script], [tx_output_value_at_script],
    [tx_input_value_at_script], [sum_output_asset_at_script], and
    [sum_input_asset_at_script]. D-L (gap-closure 2026-10-03) adds the
    output-datum read relations [tx_output_datum],
    [tx_output_datum_integer], and [tx_output_datum_bytes]. Fixture
    indices are zero-based; external IDs are fixture-index/value-bound,
    not
    source-location-bound. Typed tables retain complete [Fact_catalog]
    tuples. Source facts and external fixture rows remain separate. The
    enumerated value relations materialize fixture rows with Set semantics;
    the summed-asset relations are computed by the reference executor
    (exactly one det solution per ground key, absent assets totaling zero)
    and carry no fixture rows. Script-party rows canonicalize the script
    hash to its decoded 28-byte payload, so a quoted typed credential
    constant joins a context-derived credential bytewise. The
    output-datum relations materialize one row per datum (tag view) or
    per typed datum field (field reads) with Set semantics; a read
    demanding a datum shape the output does not carry has no row, so the
    policy fails closed at the read.  T-L (gap-closure 2026-10-03) adds the validity upper-bound views [tx_validity_end] (the finite-case readable bound) and
    [tx_validity_strict_before] (the strict upper-bound fence); bounds are POSIX ms; the closed bound [u]
    means "valid through u"; an infinite (absent) upper bound fails every upper-bound view closed. XR (gap-closure 2026-10-03) adds the rewarding
    purpose boundary: [reward_pubkey_credential] /
    [reward_script_credential] read the REWARDING ScriptInfo's stake
    credential from the context fixture only (one typed Set row for the
    credential's kind, zero rows for the other kind or a non-rewarding
    context — fail-closed, never a fabricated identity), and
    [tx_pubkey_withdrawal] / [tx_script_withdrawal] /
    [withdrawal_count] read the transaction's withdrawals view (the
    claimed lovelace keyed by the decoded stake credential payload, and
    the transaction-level count; every view is semidet and an absent
    withdrawals fixture materializes zero rows — no default count). Stake-credential fixture
    values canonicalize to their decoded 28-byte payload, so a quoted
    typed credential constant joins a context-derived credential bytewise.
    ML (residual-closure R3 2026-10-08) adds the minting purpose boundary:
    [mint_policy_id] reads the MINTING ScriptInfo's PolicyId from the
    context fixture only (one typed Set row for a minting context, zero
    rows for a non-minting or absent context — fail-closed), and
    [tx_mint_asset] / [mint_asset_count] read the transaction's mint view
    (the minted assets keyed by a ground policy — names and quantities,
    a negative quantity a burn — and the transaction-level distinct-asset
    count over the same mint map [tx_mint] enumerates; every view is
    fail-closed on an absent fixture — no default policy id, asset, or
    count). XL (residual-closure R3 wave 2, 2026-10-08) adds the
    certifying, voting, and proposing purpose boundaries:
    [cert_kind] / [cert_pubkey_credential] / [cert_script_credential] read
    the CERTIFYING ScriptInfo's TxCert (which certificate kind, and its
    credential payload), [voter_role] / [voter_pubkey_credential] /
    [voter_script_credential] read the VOTING ScriptInfo's Voter (which
    role voted, and its key payload), and [proposal_action] /
    [proposal_deposit] read the PROPOSING ScriptInfo's ProposalProcedure
    (which governance action, and the deposit). Every view is semidet,
    identity-from-context only (FAM-2 — one typed Set row for a context
    carrying a matching payload kind, zero rows for the other kind or an
    absent fixture — fail-closed, never a fabricated certificate, voter,
    or proposal; a stake-pool voter's bare pool key hash rides the pubkey
    payload domain, the same 28-byte pubkey-domain bytestring at the
    ScriptInfo data level). This module does not decode
    [ScriptContext], lower residuals/UPLC, execute queries, or decide
    validator outcomes. *)

type relation_kind =
  | Tx_signatory
  | Tx_validity_lower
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
  | Reward_pubkey_credential
  | Reward_script_credential
  | Tx_pubkey_withdrawal
  | Tx_script_withdrawal
  | Withdrawal_count
  | Mint_policy_id
  | Tx_mint_asset
  | Mint_asset_count
  | Mint_policy_asset_count
  | Cert_kind
  | Cert_pubkey_credential
  | Cert_script_credential
  | Voter_role
  | Voter_pubkey_credential
  | Voter_script_credential
  | Proposal_action
  | Proposal_deposit

(** The exact declared signatures are registry-enforced: [own_script_hash]
    is [(script_hash::out) is semidet]; the at-script probes key the script
    column [in] (a ground credential, or the variable bound by
    [own_script_hash]) and carry Out asset/quantity columns; the at-script
    sums are [(script_hash::in, currency_symbol::in, token_name::in,
    integer::out) is det]. *)

(** D-L (gap-closure 2026-10-03): one raw Constr datum field of an output
    datum fixture — an [Integer] or raw [bytes] payload. The typed read
    relations project one row per field of the matching kind. *)
type datum_field = Datum_integer of Z.t | Datum_bytes of string

(** An output-datum fixture row is (party, constructor tag, fields): the
    raw Constr datum carried by the tx output at [party]. The tag must be
    non-negative, the field list bounded, the party an outputs fixture
    party, and a party may not carry more datum rows than outputs;
    otherwise the analyze step fails closed with a located diagnostic. *)
type output_datum_fixture =
  Cabol_kernel.Types.Pub_key_hash.t * Z.t * datum_field list

(** XR (gap-closure 2026-10-03): a V3 stake credential — the reward
    recipient the REWARDING ScriptInfo carries, and the keys of the
    transaction's withdrawals map. Pubkey and script credentials are
    distinct stake credentials even at equal payload bytes. *)
type stake_credential =
  | Pubkey_stake of Cabol_kernel.Types.Pub_key_hash.t
  | Script_stake of Cabol_kernel.Types.Script_hash.t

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
  (* T-L (gap-closure 2026-10-03): the finite upper-bound view
     materializes its 0-or-1-row fixture table with the same typed Set
     semantics as the lower bound. *)
  validity_end_fixture_row_identity : semantic_status;
  (* T-L: the strict upper-bound fence is computed at call time; an
     infinite upper bound is FALSE for every bound. *)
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
     implemented and validated, not fixture-materialized. *)
  summed_asset_computed_semantics : semantic_status;
  (* I-L (gap-closure 2026-10-03): own_script_hash materializes exactly one
     context-derived row (the running validator's own V3 script credential
     payload) with the typed Set fixture semantics. *)
  own_script_hash_fixture_row_identity : semantic_status;
  (* I-L: the at-script value relations materialize script-party rows whose
     script_hash column is canonicalized to the decoded 28-byte payload, so
     a quoted typed constant (datum-declared credential) joins bytewise. *)
  script_party_enumerated_fixture_row_identity : semantic_status;
  (* D-L (gap-closure 2026-10-03): the output-datum relations materialize
     the raw Constr datum an output carries, one typed Set row per datum
     (tag view) or per typed field (field reads). Supported records that
     this fixture-materialized read semantics is implemented and
     validated. *)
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
     view materializes the transaction's mint rows under a ground policy;
     the count view materializes exactly one row for a supplied mint
     fixture and zero rows when the fixture is absent (no default count). *)
  minting_boundary_fixture_row_identity : semantic_status;
  (* XL (residual-closure R3 wave 2, 2026-10-08): the certifying purpose
     head reads the CERTIFYING ScriptInfo's TxCert from the context fixture
     only (the kind tag and the credential payload; one row per declared
     view for a certifying context carrying a matching payload kind, zero
     rows for the other kind or a non-certifying context — fail-closed,
     never a fabricated certificate). *)
  certifying_boundary_fixture_row_identity : semantic_status;
  (* XL: the voting purpose head reads the VOTING ScriptInfo's Voter from
     the context fixture only (the role tag and the key payload; one row per
     declared view for a voting context carrying a matching payload kind,
     zero rows for the other kind or a non-voting context — fail-closed,
     never a fabricated voter). A stake-pool voter's payload is the bare
     pool key hash and rides the pubkey payload domain. *)
  voting_boundary_fixture_row_identity : semantic_status;
  (* XL: the proposing purpose head reads the PROPOSING ScriptInfo's
     ProposalProcedure from the context fixture only (the governance-action
     tag and the deposit; one row per declared view for a proposing context,
     zero rows for a non-proposing context — fail-closed, never a
     fabricated proposal). *)
  proposing_boundary_fixture_row_identity : semantic_status;
  (* [Supported] per the 2026-11-14 "every output counts" decision: the
     shared on-chain residual paid-value walk sums every output, matching
     this model, which materializes one tx_output row per output index
     (byte-identical outputs are distinct rows). *)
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
  (** T-L: the interval's effective upper bound as fixed by the fixture —
      [Some u] is the finite closed bound "valid through u"; [None] is the
      infinite upper bound (and the absent-fixture case), which fails
      every upper-bound view closed. *)
  validity_upper : Z.t option;
  validity_end : typed_external_relation;
  outputs : typed_external_relation;
  redeemer_int : typed_external_relation;
  output_assets : typed_external_relation;
  output_lovelace : typed_external_relation;
  input_assets : typed_external_relation;
  mint : typed_external_relation;
  (* I-L (gap-closure 2026-10-03): own-script identity + script-party value
     probes. [own_script_hash] carries the single context-derived credential
     row; the *_at_script tables enumerate the transaction's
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
  mint_policy_assets : typed_external_relation;
  (* XL (residual-closure R3 wave 2, 2026-10-08): the certifying, voting,
     and proposing purpose boundaries. Each purpose-head view carries at
     most one context-derived row; an absent fixture materializes zero
     rows — fail-closed. *)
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

val validate_checked_program :
  Checked.program -> (reserved_declaration, error) result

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

val validate_registry : Checked.program -> (reserved_registry, error) result

(** An asset fixture row is (party, currency_symbol, token_name, quantity)
    with the currency symbol exactly 56 hex characters (28 bytes) and the
    token name 0-64 hex characters (0-32 bytes); a mint fixture row is
    (currency_symbol, token_name, quantity) where a negative quantity is a
    burn; an output-datum fixture row is {!output_datum_fixture}. Malformed
    structure fails the analyze step (CLOG-E2513 and the D-L codes).

    T-L: [validity_upper] is the interval's upper bound in POSIX ms —
    [Some u] the finite closed bound ("valid through u"), [None] the
    infinite upper bound. It is admissible only when the program declares
    [tx_validity_end] or [tx_validity_strict_before] (CLOG-E2512
    otherwise); both views fail closed when it is absent. *)
val analyze_source :
  ?filename:string ->
  bounds:Planner.finite_bound list ->
  ?signatories:Cabol_kernel.Types.Pub_key_hash.t list ->
  ?validity_lower:Z.t ->
  ?validity_upper:Z.t ->
  ?outputs:(Cabol_kernel.Types.Pub_key_hash.t * Z.t) list ->
  ?redeemer_int:Z.t ->
  ?output_assets:(Cabol_kernel.Types.Pub_key_hash.t * string * string * Z.t) list ->
  ?input_assets:(Cabol_kernel.Types.Pub_key_hash.t * string * string * Z.t) list ->
  ?mint:(string * string * Z.t) list ->
  (* ML (residual-closure R3 2026-10-08): the MINTING ScriptInfo's PolicyId
     (identity-from-context only — exactly 56 hexadecimal characters; a
     fixture without the exact mint_policy_id declaration is CLOG-E2979; a
     malformed width is CLOG-E2513). The keyed mint view tx_mint_asset and
     the count view mint_asset_count share the tx_mint mint-map fixture
     (each (currency symbol, token name) asset at most once, per the V-L
     map law); absent fixtures materialize zero rows — the views fail
     closed, never a default policy id, asset, or count. *)
  ?minting_policy:string ->
  (* I-L (gap-closure 2026-10-03): the running validator's own V3 script
     credential payload and the script-credentialed output/input fixtures.
     Script hashes must be exactly 56 hexadecimal characters (28 bytes) and
     canonicalize to their decoded payload at materialization. *)
  ?own_script_hash:Cabol_kernel.Types.Script_hash.t ->
  ?outputs_at_script:(Cabol_kernel.Types.Script_hash.t * Z.t) list ->
  ?output_assets_at_script:
    (Cabol_kernel.Types.Script_hash.t * string * string * Z.t) list ->
  ?input_assets_at_script:
    (Cabol_kernel.Types.Script_hash.t * string * string * Z.t) list ->
  ?output_datums:output_datum_fixture list ->
  (* XR (gap-closure 2026-10-03): the REWARDING ScriptInfo's stake
     credential (identity-from-context only — a fixture without the exact
     reward view declaration is CLOG-E2690) and the transaction's
     withdrawals map (each stake credential at most once, non-negative
     lovelace; a fixture without an exact withdrawals-family declaration is
     CLOG-E2691; violations are located CLOG-E2692/E2693). Absent fixtures
     materialize zero rows — the views fail closed, never a default
     identity or count. *)
  ?reward_credential:stake_credential ->
  ?withdrawals:(stake_credential * Z.t) list ->
  (* XL (residual-closure R3 wave 2, 2026-10-08): the CERTIFYING
     ScriptInfo's certificate ((kind tag, credential payload) — a fixture
     without an exact cert-family declaration is CLOG-E3040, a negative kind
     tag CLOG-E3073, a malformed payload width CLOG-E2513), the VOTING
     ScriptInfo's Voter ((role tag, key payload) — a fixture without an
     exact voter-family declaration is CLOG-E3059, a negative role tag
     CLOG-E3074; a stake-pool voter's bare pool key hash rides the pubkey
     payload domain), and the PROPOSING ScriptInfo's ProposalProcedure
     ((governance-action tag, deposit) — a fixture without an exact
     proposing-family declaration is CLOG-E3072, a negative action tag
     CLOG-E3075, a negative deposit CLOG-E3076). Identity-from-context
     only; absent fixtures materialize zero rows — the views fail closed,
     never a default certificate, voter, or proposal. *)
  ?certifying_cert:int * stake_credential ->
  ?voter:int * stake_credential ->
  ?proposal_procedure:int * Z.t ->
  string -> (t, error) result

val relation_name : relation_kind -> string

(** Rebuild every external table from its ordered raw origins and compare it
    with the supplied analysis.  This is the fail-closed seam used before
    Reference execution. *)
val validate_external_tables : t -> (unit, error) result

val explain : t -> string
val format_error : error -> string
val string_of_error : error -> string
