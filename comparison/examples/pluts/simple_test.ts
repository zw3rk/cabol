// Simple test validator for plu-ts
import { 
  pfn,
  PPubKeyHash,
  PScriptContext,
  bool
} from "@harmoniclabs/plu-ts";

// Very simple validator that always succeeds
export const simpleValidator = pfn([
  PPubKeyHash.type,
  PPubKeyHash.type, 
  PScriptContext.type
], bool)
((_datum, _redeemer, _ctx) => {
  // Always return true
  return true;
});