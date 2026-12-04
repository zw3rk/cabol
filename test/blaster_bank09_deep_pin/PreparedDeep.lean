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

#import_uplc bank_09_twin_bank_double_satisfaction_defectObligationValidator PlutusV3 single_cbor_hex "artifacts/bank_09_twin_bank_double_satisfaction_defect.single-cbor.hex"

-- Deep pin + trampoline/isDefEq residualization (bank-05 pattern).
#prep_uplc applied_bank_09_deep bank_09_twin_bank_double_satisfaction_defectObligationValidator bank09DeepPinnedSpendingInputs 10000

def cabolBlasterPrepFuelDeep : Nat := 10000
