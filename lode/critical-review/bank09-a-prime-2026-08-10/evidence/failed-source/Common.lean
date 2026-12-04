import PlutusCore.Data
import PlutusCore.Integer
import PlutusCore.UPLC
import CardanoLedgerApi.V3
import CardanoLedgerApi.V3.Contexts
import CabolBlaster.PinnedConversion
import CabolBlaster.ObsCongruenceProbeBase

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.Integer (Integer)
open PlutusCore.UPLC
open Bank09CongruenceProbe

namespace Bank09Aprime

abbrev bank09Rep (b0 b1 w : Integer) : ScriptContext :=
  bank09Representative3x2Ctx b0 b1 w

abbrev bank09Pin (b0 b1 w : Integer) : ScriptContext :=
  bank09_pin_of (bank09Rep b0 b1 w)

end Bank09Aprime
