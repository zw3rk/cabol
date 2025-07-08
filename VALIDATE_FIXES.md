# VALIDATE Statement Fix Plan

## Current Issues

### 1. VALIDATE SIGNATURE Misimplementation
**Problem**: `VALIDATE SIGNATURE OF X` is incorrectly mapped to `verifyEd25519Signature`
**Current**: Generates `(builtin verifyEd25519Signature) [pkh]` - missing message and signature
**Should be**: Check if PKH is in transaction signatories list

### 2. VALIDATE TIME-RANGE Implementation
**Problem**: Time validation generates placeholder or incomplete code
**Should be**: Properly extract and check transaction validity interval

## Required Fixes

### Fix 1: Change VALIDATE SIGNATURE semantics
Instead of `VerifyEd25519Signature`, it should:
1. Get transaction signatories from script context
2. Check if the given PKH is in the signatories list
3. Return error if not found

### Fix 2: Implement proper TIME-RANGE validation
1. Extract validity range from script context
2. For AFTER: Check range.start >= timestamp
3. For BEFORE: Check range.end <= timestamp

### Fix 3: Update CPS transformation
The transformation needs to:
1. Access script context properly
2. Navigate to the correct fields
3. Generate appropriate comparison logic

## Implementation Plan

1. **Update AST** (if needed): Ensure VALIDATE types capture all needed info
2. **Fix CPS transformation**: Generate correct logic for each VALIDATE type
3. **Update codegen**: Remove incorrect builtin mappings
4. **Add tests**: Ensure all VALIDATE patterns work correctly

## Example Transformations

### VALIDATE SIGNATURE OF BENEFICIARY-PKH
Should generate logic equivalent to:
```
signatories = scriptContext.txInfo.signatories
found = any (λsig. sig == beneficiaryPKH) signatories
if not found then error "Not signed by beneficiary"
```

### VALIDATE TIME-RANGE IS AFTER DEADLINE
Should generate logic equivalent to:
```
validRange = scriptContext.txInfo.validRange
if validRange.start < deadline then error "Too early"
```