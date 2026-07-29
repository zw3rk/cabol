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

#import_uplc bank_05_misconfiguration_fake_config_defectObligationValidator PlutusV3 single_cbor_hex "artifacts/bank_05_misconfiguration_fake_config_defect.single-cbor.hex"

-- Opus C deep pin + trampoline/isDefEq residualization (Halt≥1 measured on concrete).
#prep_uplc applied_bank_05_deep bank_05_misconfiguration_fake_config_defectObligationValidator bank05DeepPinnedSpendingInputs 10000

def cabolBlasterPrepFuelDeep : Nat := 10000
