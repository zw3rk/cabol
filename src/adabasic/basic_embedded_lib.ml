(** EP-ADABASIC M3: the shipped AdaBasic library, embedded in the binary.

    Each entry is a verbatim copy of its [src/adabasic/lib/*.abas] file
    (hand-synced; the M2/M4 suites guard the shape — any meaningful drift
    breaks the fixture's verdicts or the primitive dispatch, and
    comment-only drift is invisible by construction). USES resolution
    tries the embedded library after the sibling file and before the
    mined Family_datums set. [Basic_plutus_v3] reads the PlutusV3 entry
    for the TARGET import. *)

let libraries =
  [
    ( "VestingDatumV1",
      {|MODULE VestingDatumV1
TYPE VestingDatum AS RECORD
  beneficiary AS PaymentKeyHash
  deadline AS PosixTime
END TYPE
END MODULE
|} );
    ( "PlutusV3",
      {|MODULE PlutusV3
' The Plutus V3 primitive surface, imported by TARGET PlutusV3.
' Provisional DECLARE form (EP-ADABASIC M4): each declaration names its
' types, the compiler primitive it is bound to, and the purpose it
' requires. The bespoke OCaml checkers stay authoritative for operand
' laws; this module owns the names and the requirements.

DECLARE FIELD Script AS ScriptContext PRIMITIVE script READS TRANSACTION
DECLARE FIELD Redeemer AS ScriptContext PRIMITIVE redeemer READS REDEEMER
DECLARE FIELD ValidityEnd AS PosixTime PRIMITIVE validity_end READS TRANSACTION
DECLARE FIELD Signers AS LIST OF PaymentKeyHash PRIMITIVE signers READS TRANSACTION
DECLARE FIELD ValidityStart AS PosixTime PRIMITIVE validity_start READS TRANSACTION
DECLARE FIELD Datum AS Datum PRIMITIVE datum READS SPENDING

DECLARE INTRINSIC SIGNER_PRESENT(Signers AS LIST OF PaymentKeyHash, Signer AS PaymentKeyHash) AS Boolean PRIMITIVE signer_present READS NOTHING
DECLARE INTRINSIC HAS_SIGNER(Signer AS PaymentKeyHash) AS Boolean PRIMITIVE has_signer READS TRANSACTION
DECLARE INTRINSIC VALIDITY_STARTS_AT_OR_AFTER(Lower AS PosixTime, Deadline AS PosixTime) AS Boolean PRIMITIVE validity_starts_at_or_after READS NOTHING
DECLARE INTRINSIC OUTPUT_PAID_TO(Output AS TxOutput, Beneficiary AS PaymentKeyHash) AS Boolean PRIMITIVE output_paid_to READS TRANSACTION
DECLARE INTRINSIC TRANSACTION_SIGNED_BY(Signer AS PaymentKeyHash) AS Boolean PRIMITIVE transaction_signed_by READS TRANSACTION
DECLARE INTRINSIC TRANSACTION_REDEEMER_MESSAGE(Message AS ByteString) AS Boolean PRIMITIVE transaction_redeemer_message READS REDEEMER
DECLARE INTRINSIC TRANSACTION_AUTHORITY_SPENT(TxId AS TxId, Index AS Integer) AS Boolean PRIMITIVE transaction_authority_spent READS TRANSACTION
DECLARE INTRINSIC TRANSACTION_MINTS_EXACTLY_ONE() AS Boolean PRIMITIVE transaction_mints_exactly_one READS TRANSACTION
DECLARE INTRINSIC TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline AS PosixTime) AS Boolean PRIMITIVE transaction_validity_starts_at_or_after READS TRANSACTION
DECLARE INTRINSIC TRANSACTION_VALIDITY_STARTS_AFTER(Deadline AS PosixTime) AS Boolean PRIMITIVE transaction_validity_starts_after READS TRANSACTION
DECLARE INTRINSIC VALUE_PAID_TO_AT_LEAST(Beneficiary AS PaymentKeyHash, Minimum AS Lovelace OR Integer) AS Boolean PRIMITIVE value_paid_to_at_least READS TRANSACTION
DECLARE INTRINSIC SHA2_256_EQ(Preimage AS ByteString, Digest AS ByteString) AS Boolean PRIMITIVE sha2_256_eq READS NOTHING
DECLARE INTRINSIC OUTPUTS_PAY_ASSET_AT_LEAST(Beneficiary AS PaymentKeyHash, Policy AS ByteString, Name AS ByteString, Bound AS Integer) AS Boolean PRIMITIVE outputs_pay_asset_at_least READS TRANSACTION
DECLARE INTRINSIC INPUTS_PAY_ASSET_AT_LEAST(Policy AS ByteString, Name AS ByteString, Bound AS Integer) AS Boolean PRIMITIVE inputs_pay_asset_at_least READS TRANSACTION
DECLARE INTRINSIC MINTS_ASSET_AT_LEAST(Policy AS ByteString, Name AS ByteString, Bound AS Integer) AS Boolean PRIMITIVE mints_asset_at_least READS TRANSACTION
DECLARE INTRINSIC OUTPUT_PAID_ANY_ASSET(Beneficiary AS PaymentKeyHash, Policy AS ByteString, Name AS ByteString) AS Boolean PRIMITIVE output_paid_any_asset READS TRANSACTION
DECLARE INTRINSIC CONTINUATION_DATUM_INT_AT_LEAST(Party AS PaymentKeyHash, Tag AS Integer, Arity AS Integer, Field AS Integer, Bound AS Integer OR PosixTime) AS Boolean PRIMITIVE continuation_datum_int_at_least READS TRANSACTION
DECLARE INTRINSIC CONTINUATION_DATUM_BYTES_EQUAL(Party AS PaymentKeyHash, Tag AS Integer, Arity AS Integer, Field AS Integer, Expected AS PaymentKeyHash OR TxId OR ByteString) AS Boolean PRIMITIVE continuation_datum_bytes_equal READS TRANSACTION
DECLARE INTRINSIC OWN_SCRIPT_CREDENTIAL_EQ(Credential AS Credential) AS Boolean PRIMITIVE own_script_credential_eq READS SPENDING
DECLARE INTRINSIC OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT(Policy AS ByteString, Name AS ByteString, Bound AS Integer) AS Boolean PRIMITIVE outputs_pay_asset_at_least_own_script READS SPENDING
DECLARE INTRINSIC OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT(Policy AS ByteString, Name AS ByteString) AS Boolean PRIMITIVE output_paid_any_asset_own_script READS SPENDING
DECLARE INTRINSIC REWARD_CREDENTIAL_EQ(Credential AS Credential) AS Boolean PRIMITIVE reward_credential_eq READS REWARDING
DECLARE INTRINSIC REWARD_PAYS_TO_KEY(Key AS PaymentKeyHash) AS Boolean PRIMITIVE reward_pays_to_key READS REWARDING
DECLARE INTRINSIC REWARD_WITHDRAWN_PRESENT() AS Boolean PRIMITIVE reward_withdrawn_present READS REWARDING
DECLARE INTRINSIC REWARD_WITHDRAWN_AT_LEAST(Bound AS Integer) AS Boolean PRIMITIVE reward_withdrawn_at_least READS REWARDING
DECLARE INTRINSIC MINTS_OWN_ASSET_AT_LEAST(Name AS ByteString, Bound AS Integer) AS Boolean PRIMITIVE mints_own_asset_at_least READS MINTING
DECLARE INTRINSIC MINTS_OWN_ASSET_PRESENT(Name AS ByteString) AS Boolean PRIMITIVE mints_own_asset_present READS MINTING
DECLARE INTRINSIC MINTS_OWN_ASSETS_EXACTLY(Count AS Integer) AS Boolean PRIMITIVE mints_own_assets_exactly READS MINTING
DECLARE INTRINSIC CERT_AT_INDEX(Index AS Integer) AS Boolean PRIMITIVE cert_at_index READS CERTIFYING
DECLARE INTRINSIC CERT_CREDENTIAL_IS(Credential AS Credential) AS Boolean PRIMITIVE cert_credential_is READS CERTIFYING
DECLARE INTRINSIC VOTER_IS_COMMITTEE() AS Boolean PRIMITIVE voter_is_committee READS VOTING
DECLARE INTRINSIC VOTER_IS_DREP() AS Boolean PRIMITIVE voter_is_drep READS VOTING
DECLARE INTRINSIC VOTER_IS_STAKE_POOL() AS Boolean PRIMITIVE voter_is_stake_pool READS VOTING
DECLARE INTRINSIC VOTER_CREDENTIAL_IS(Credential AS Credential) AS Boolean PRIMITIVE voter_credential_is READS VOTING
DECLARE INTRINSIC PROPOSAL_DEPOSIT_AT_LEAST(Bound AS Integer) AS Boolean PRIMITIVE proposal_deposit_at_least READS PROPOSING
DECLARE INTRINSIC PROPOSAL_ACTION_IS(Kind AS GovernanceAction) AS Boolean PRIMITIVE proposal_action_is READS PROPOSING
END MODULE
|} );
  ]

let key = String.lowercase_ascii

let find name =
  match
    List.find_opt
      (fun (lib, _) -> String.equal (key lib) (key name))
      libraries
  with
  | Some (_, content) -> Some content
  | None -> None
