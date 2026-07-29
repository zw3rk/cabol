import Blaster
import PlutusCore.Data
import PlutusCore.UPLC
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Spec
import CabolBlaster.PinnedConversion

open CardanoLedgerApi.V3
open PlutusCore.UPLC.Utils

set_option maxHeartbeats 0

#import_uplc bank_01_deposit_owner_takeover_defectObligationValidator PlutusV3 single_cbor_hex "artifacts/bank_01_deposit_owner_takeover_defect.single-cbor.hex"

#prep_uplc applied_bank_01_deep bank_01_deposit_owner_takeover_defectObligationValidator bank01DeepPinnedSpendingInputs 10000

def cabolBlasterPrepFuelDeep : Nat := 10000
