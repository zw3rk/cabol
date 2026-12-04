# CABOL Cleanup Phase 6: Grammar Conflicts and Missing Features

## Current Status

### Completed in Previous Phases
- Fixed PIC clause parsing with context-sensitive lexing (18/20 tests passing)
- Fixed GO-BACK keyword recognition 
- Removed COMPUTATIONAL-5 (keeping only COMP-5)
- Removed non-standard IF FUNCTION feature (reduced conflicts from 64 to 49)

### Current Parser Conflicts
- 4 shift/reduce conflicts
- 45 reduce/reduce conflicts (down from 60)

## Detailed Conflict Analysis

### 1. Qualified Field Ambiguity (Major Source)
The parser cannot distinguish between:
- Condition: `IDENTIFIER OF IDENTIFIER` (e.g., `POLICY-ID OF DATUM-RECORD`)
- Operand: `IDENTIFIER OF IDENTIFIER` (same syntax)

This creates reduce/reduce conflicts when parsing expressions like:
```cobol
IF POLICY-ID OF DATUM-RECORD = EXPECTED-POLICY
```

### 2. IN Operator Conflicts
The `IN` keyword creates shift/reduce conflicts:
- As an operator: `ITEM IN ARRAY`
- Potential confusion with qualified references

### 3. Multi-level Qualified References
Three-level qualifications create additional ambiguity:
```cobol
IDENTIFIER OF IDENTIFIER OF IDENTIFIER
```

## Missing COBOL Features

### 1. REDEFINES Clause
Standard COBOL feature for reinterpreting storage:
```cobol
01 DATE-RECORD.
   05 DATE-YYYYMMDD PIC 9(8).
   05 DATE-PARTS REDEFINES DATE-YYYYMMDD.
      10 YEAR PIC 9(4).
      10 MONTH PIC 99.
      10 DAY PIC 99.
```

### 2. STRING/UNSTRING Statements
String manipulation statements:
```cobol
STRING field1 DELIMITED BY SIZE
       field2 DELIMITED BY "-"
       INTO result-field
END-STRING

UNSTRING input-field
         DELIMITED BY "," OR ";"
         INTO field1 field2 field3
END-UNSTRING
```

### 3. SET Statement
Used for various assignments:
```cobol
SET index-var TO 1
SET condition-name TO TRUE
SET pointer-var TO ADDRESS OF data-item
```

### 4. INSPECT Statement Variants
Currently limited, missing:
- INSPECT REPLACING
- INSPECT CONVERTING
- Multiple TALLYING clauses

### 5. SEARCH Statement
Table searching:
```cobol
SEARCH table-name
    AT END imperative-statement
    WHEN condition imperative-statement
END-SEARCH
```

### 6. CALL Statement
For calling external programs/paragraphs:
```cobol
CALL "PROGRAM-NAME" USING param1 param2
```

## Phase 6 Implementation Plan

### Step 1: Resolve Grammar Conflicts (Priority: High)

#### 1.1 Fix Qualified Field Ambiguity
- **Option A**: Use semantic analysis instead of syntactic disambiguation
  - Parse all qualified references as operands initially
  - Determine if it's a condition during semantic analysis
- **Option B**: Introduce context-sensitive parsing
  - Track whether we're in a condition or expression context
- **Option C**: Refactor grammar to be more explicit
  - Separate condition_qualified from operand_qualified

#### 1.2 Fix IN Operator Conflicts
- Add explicit precedence for IN operator
- Consider making IN a special case in conditions

#### 1.3 Simplify Multi-level Qualifications
- Limit to 2 levels initially
- Add 3+ levels as a future enhancement

### Step 2: Add REDEFINES Clause (Priority: High)
1. Update lexer to recognize REDEFINES keyword
2. Extend data_description in AST:
   ```ocaml
   type data_description = {
     level : level_number;
     name : identifier;
     picture : string option;
     usage : usage option;
     redefines : identifier option;  (* Add this *)
     (* ... other fields ... *)
   }
   ```
3. Update parser grammar
4. Handle in CPS transformation (redefines creates aliases)

### Step 3: Add STRING/UNSTRING (Priority: Medium)
1. Add STRING and UNSTRING tokens to lexer
2. Define AST nodes:
   ```ocaml
   | StringStmt of string_stmt
   | UnstringStmt of unstring_stmt
   ```
3. Implement grammar rules
4. Transform to appropriate UPLC string operations

### Step 4: Add SET Statement (Priority: Medium)
1. Add SET token to lexer
2. Define AST node for various SET forms
3. Implement grammar rules
4. Handle different SET variants in CPS transform

### Step 5: Enhance INSPECT (Priority: Low)
1. Add REPLACING and CONVERTING variants
2. Support multiple TALLYING clauses
3. Update CPS transformation

### Step 6: Add SEARCH Statement (Priority: Low)
1. Add SEARCH, AT, END tokens
2. Define AST structure
3. Implement linear search in CPS

### Step 7: Add CALL Statement (Priority: Low)
1. Add CALL and USING tokens
2. Define AST structure
3. Map to function calls in CPS

## Testing Strategy

### For Grammar Fixes
1. Create minimal test cases for each conflict type
2. Ensure no regression in existing tests
3. Verify conflict count reduces

### For New Features
1. Create test contracts for each feature
2. Test both positive and negative cases
3. Verify CPS transformation correctness
4. Check UPLC generation

## Success Criteria

### Phase 6 Complete When:
1. Parser conflicts reduced to < 10 total
2. REDEFINES clause fully implemented
3. STRING/UNSTRING statements working
4. SET statement implemented
5. All tests passing (target: 20/20)
6. Documentation updated

## Risk Mitigation

### Grammar Conflicts
- If conflicts persist, consider using GLR parsing or backtracking
- Document any remaining conflicts with workarounds

### Feature Complexity
- Implement features incrementally
- Start with simple cases, add complexity gradually
- Defer complex features to Phase 7 if needed

## Next Steps

1. Start with grammar conflict resolution (Step 1)
2. Implement REDEFINES as it's most commonly needed
3. Add STRING/UNSTRING for practical string handling
4. Continue with remaining features based on user needs