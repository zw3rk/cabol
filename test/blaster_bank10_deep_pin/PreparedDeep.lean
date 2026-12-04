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

#import_uplc bank_10_transfer_negative_second_output_defectObligationValidator PlutusV3 single_cbor_hex "artifacts/bank_10_transfer_negative_second_output_defect.single-cbor.hex"

#prep_uplc applied_bank_10_deep bank_10_transfer_negative_second_output_defectObligationValidator bank10DeepPinnedSpendingInputs 10000

def cabolBlasterPrepFuelDeep : Nat := 10000
