import CabolBlaster.Common

open CardanoLedgerApi.V3
open PlutusCore.Integer (Integer)
open Bank09CongruenceProbe

namespace Bank09Aprime

theorem bank09_obs_eq_3x2_witness' :
    bank09ObsEq (bank09Rep 0 0 1) (bank09Pin 0 0 1) := by
  exact bank09_obs_eq_3x2_witness

theorem bank09_rep_bank_inputs (b0 b1 w : Integer) :
    (bank09ProgramObs.ofContext (bank09Rep b0 b1 w)).bankInputs = 2 := by
  rfl

theorem bank09_pin_bank_inputs (b0 b1 w : Integer) :
    (bank09ProgramObs.ofContext (bank09Pin b0 b1 w)).bankInputs = 2 := by
  rfl

end Bank09Aprime
