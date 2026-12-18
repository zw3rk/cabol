import Lake
open Lake DSL

package «cabol_blaster_safety» where

require Blaster from "vendor/Blaster"
require PlutusCore from "vendor/PlutusCore"
require «CardanoLedgerApi» from "vendor/CardanoLedgerApi"

@[default_target]
lean_lib «CabolBlasterSafety» where
