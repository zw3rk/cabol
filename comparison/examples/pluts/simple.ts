// Simple test validator for plu-ts
import {
  bool,
  pBool,
  pfn,
  unit
} from "@harmoniclabs/plu-ts";

// Always succeeds validator
export const validator = pfn([
  unit,
  unit,
  unit
], bool)
((_datum, _redeemer, _ctx) => {
  return pBool(true);
});