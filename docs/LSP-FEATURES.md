# CABOL Language Server Protocol Features

This document describes the concrete features provided by the CABOL LSP server and what developers can expect when using it with their IDE.

## Core Features

### 1. Syntax Diagnostics (Real-time)

The LSP provides immediate feedback on syntax errors as you type:

- **Parse errors**: Identifies incorrect syntax with enhanced error messages
- **Lexical errors**: Catches invalid tokens and malformed identifiers
- **Structure validation**: Ensures proper COBOL division structure

**Example Error Messages:**
```
test.cabol:26:38: Syntax error

  26 | 10 SIGNATORIES OCCURS 10.
     |                          ^

Error: Missing TIMES keyword after OCCURS

Expected: OCCURS <number> TIMES
Example:  OCCURS 10 TIMES
```

### 2. Semantic Validation

Beyond syntax, the LSP validates semantic correctness:

- **Undefined variables**: Detects use of undeclared identifiers
- **Duplicate declarations**: Warns about variables declared multiple times
- **Contract consistency**: Ensures CONTRACT-ID matches END CONTRACT name
- **Required elements**: Checks for mandatory MAIN paragraph

### 3. Hover Information

Hover over any identifier to see:

- **Variable details**:
  - Picture clause (e.g., `PIC X(32)`)
  - Usage type (DISPLAY, COMP-5, BINARY)
  - Level number
- **Condition names**: Shows associated values (88-level items)
- **Paragraphs**: Identifies as procedure/function
- **Keywords**: Provides keyword documentation

**Example Hover:**
```markdown
**my-variable** (variable)

Picture: `X(32)`
Usage: DISPLAY
```

### 4. Go to Definition (F12)

Jump directly to where symbols are defined:

- Variables → DATA DIVISION declaration
- Paragraphs → PROCEDURE DIVISION definition
- Condition names → 88-level declaration

### 5. Find All References (Shift+F12)

Find all occurrences of a symbol:

- Variable usage in MOVE, ADD, COMPUTE statements
- Paragraph calls via PERFORM
- Condition name usage in IF statements

### 6. Code Completion (Ctrl+Space)

Context-aware suggestions based on cursor position:

- **After PERFORM**: Suggests available paragraph names
- **After MOVE/ADD/COMPUTE**: Suggests declared variables
- **After IF**: Suggests condition names and variables
- **After PIC**: Provides picture clause templates
- **Division keywords**: Completes IDENTIFICATION, ENVIRONMENT, etc.

**Example Completions:**
```cobol
PERFORM |  → suggests: MAIN, VALIDATE-DATA, CHECK-BALANCE
MOVE x TO | → suggests: my-variable, counter, total-amount
PIC | → suggests: X(10), 9(5), S9(7)V99
```

### 7. Document Symbols (Ctrl+Shift+O)

Quick navigation within file showing hierarchical structure:

```
📄 test-contract
  └─ 📁 DATA DIVISION
      └─ 📁 WORKING-STORAGE
          ├─ 📊 my-variable
          ├─ 📊 my-counter
          └─ 📊 my-flag
              ├─ ✓ is-valid
              └─ ✓ is-invalid
  └─ 📁 PROCEDURE DIVISION
      ├─ 🔧 MAIN
      └─ 🔧 VALIDATE-DATA
```

### 8. Document Formatting (Shift+Alt+F)

Automatic formatting with proper COBOL indentation:

- Divisions at column 1
- Section headers at column 1
- Level numbers properly aligned
- Statements indented within paragraphs
- Nested constructs (IF/EVALUATE) indented

### 9. Syntax Highlighting

Full TextMate grammar support for:

- Keywords (blue)
- String literals (green)
- Numbers (orange)
- Comments (gray)
- Picture clauses (special highlighting)
- Level numbers (bold)

## Usage Tips

### Setting Up

1. **Ensure LSP is running**: Check status bar shows "CABOL LSP"
2. **View diagnostics**: Output panel → "CABOL Language Server"
3. **Configure path**: Set `cabol.serverPath` if not in PATH

### Common Workflows

**Writing a new contract:**
1. Start with `IDENT` and press Tab → expands to IDENTIFICATION DIVISION
2. Use completion to fill in divisions
3. Hover over keywords for syntax reminders
4. F12 to jump between declaration and usage

**Debugging issues:**
1. Red squiggles show errors immediately
2. Hover for detailed error explanation
3. Check Output panel for additional context
4. Use Find References to track variable usage

**Refactoring code:**
1. F12 to go to definition
2. Shift+F12 to find all references
3. Use document symbols for overview
4. Format document to fix indentation

### Keyboard Shortcuts Summary

| Action | Shortcut |
|--------|----------|
| Hover info | Ctrl+K Ctrl+I |
| Go to Definition | F12 |
| Peek Definition | Alt+F12 |
| Find References | Shift+F12 |
| Trigger Completion | Ctrl+Space |
| Format Document | Shift+Alt+F |
| Go to Symbol | Ctrl+Shift+O |
| Quick Fix | Ctrl+. |

## Limitations

Current limitations to be aware of:

- **Single-file analysis**: Cross-file references not yet supported
- **No rename refactoring**: F2 rename not implemented
- **Limited code actions**: No automatic fixes yet
- **No snippet expansion**: Beyond basic completion

## Troubleshooting

**No hover information:**
- Ensure file parses without errors
- Variable must be declared in DATA DIVISION
- Check LSP server is running (status bar)

**Completion not working:**
- Manually trigger with Ctrl+Space
- Ensure cursor is after a space
- Check for syntax errors above cursor

**Go to definition fails:**
- Symbol must be properly declared
- File must parse successfully
- Check Output panel for errors