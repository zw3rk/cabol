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

#import_uplc bank_07_no_mint_no_problem_token_escape_defectObligationValidator PlutusV3 single_cbor_hex "artifacts/bank_07_no_mint_no_problem_token_escape_defect.single-cbor.hex"

#prep_uplc applied_bank_07_deep bank_07_no_mint_no_problem_token_escape_defectObligationValidator bank07DeepPinnedSpendingInputs 10000

def cabolBlasterPrepFuelDeep : Nat := 10000
