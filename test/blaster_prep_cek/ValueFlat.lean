import PlutusCore.UPLC

open PlutusCore.UPLC.CekMachine
open PlutusCore.UPLC.FlatEncoding

-- Decoding failure is never evidence of a CEK rejection. These programs are
-- closed, straight-line applications of two builtins, well below 100 steps.
def main (hexPrograms : List String) : IO Unit := do
  for hex in hexPrograms do
    let some (.Program _ body) := decodeProgramFromHexString hex
      | throw (IO.userError "Flat decode failed")
    match runSteps default (initialState body) 100 with
    | .Halt (.VCon (.Integer n)) => IO.println n
    | .Error => IO.println "error"
    | _ => throw (IO.userError "unexpected CEK result")
