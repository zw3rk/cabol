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

#import_uplc bank_08_self_collision_token_escape_defectObligationValidator PlutusV3 single_cbor_hex "artifacts/bank_08_self_collision_token_escape_defect.single-cbor.hex"

#prep_uplc applied_bank_08_deep bank_08_self_collision_token_escape_defectObligationValidator bank08DeepPinnedSpendingInputs 10000

def cabolBlasterPrepFuelDeep : Nat := 10000
