import Lake
open Lake DSL

package «cabol_blaster» where

require PlutusCore from git
  "https://github.com/input-output-hk/PlutusCoreBlaster" @ "0cc9b4604afc33eb3df9c1d44faeeadf63044869"
require «CardanoLedgerApi» from git
  "https://github.com/input-output-hk/CardanoLedgerApiBlaster" @ "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0"
require Blaster from git
  "https://github.com/input-output-hk/Lean-blaster" @ "402f6d22c1fc42e6e26255faac77e15b2450e4ab"

@[default_target]
lean_lib «CabolBlaster» where
