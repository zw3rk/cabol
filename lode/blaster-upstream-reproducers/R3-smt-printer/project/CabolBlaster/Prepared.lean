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
set_option maxHeartbeats 80000000

#import_uplc blaster_input_address_lovelace_predicate_accepts_theorem_testObligationValidator PlutusV3 single_cbor_hex "artifacts/blaster_input_address_lovelace_predicate_accepts_theorem_test.single-cbor.hex"


-- `#prep_uplc` fuel bounds the generated CEK evaluator. Too-low fuel can
-- make `SCRIPT ACCEPTS` obligations falsify by evaluator exhaustion even
-- when the script accepts under a larger budget. Prefer a fuel-sufficiency
-- witness in pattern/product proofs when expected outcome is Falsified.
#prep_uplc applied_blaster_input_address_lovelace_predicate_accepts_theorem_test blaster_input_address_lovelace_predicate_accepts_theorem_testObligationValidator spendingInputs 10000

def cabolBlasterPrepFuel : Nat := 10000
