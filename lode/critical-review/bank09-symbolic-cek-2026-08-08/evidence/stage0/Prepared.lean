import Blaster
import PlutusCore.Data
import PlutusCore.UPLC
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Spec

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

-- Large finite cap (not 0): deterministic elaboration failure beats unbounded
-- wall-clock hangs when outer `timeout` is missing (e.g. macOS without GNU coreutils).
set_option maxHeartbeats 40000000

#import_uplc bank_09_twin_bank_double_satisfaction_defectObligationValidator PlutusV3 single_cbor_hex "artifacts/bank_09_twin_bank_double_satisfaction_defect.single-cbor.hex"


-- `#prep_uplc` fuel bounds the generated CEK evaluator. Too-low fuel can
-- make `SCRIPT ACCEPTS` obligations falsify by evaluator exhaustion even
-- when the script accepts under a larger budget. Prefer a fuel-sufficiency
-- witness in pattern/product proofs when expected outcome is Falsified.
#prep_uplc applied_bank_09_twin_bank_double_satisfaction_defect bank_09_twin_bank_double_satisfaction_defectObligationValidator spendingInputs 10000

def cabolBlasterPrepFuel : Nat := 10000
