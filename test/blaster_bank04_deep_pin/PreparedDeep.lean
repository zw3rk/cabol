import Blaster
import PlutusCore.Data
import PlutusCore.UPLC
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Spec
import CabolBlaster.PinnedConversion

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

set_option maxHeartbeats 0

#import_uplc bank_04_lifecycle_forged_account_defectObligationValidator PlutusV3 single_cbor_hex "artifacts/bank_04_lifecycle_forged_account_defect.single-cbor.hex"

-- Opus B deep pin: credentials + lovelace + redeemer Constr leaves.
#prep_uplc applied_bank_04_deep bank_04_lifecycle_forged_account_defectObligationValidator bank04DeepPinnedSpendingInputs 10000

def cabolBlasterPrepFuelDeep : Nat := 10000
