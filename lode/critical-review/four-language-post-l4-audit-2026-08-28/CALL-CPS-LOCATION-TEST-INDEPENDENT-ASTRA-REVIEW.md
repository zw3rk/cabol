No findings requiring changes.

Reviewed only the `test/test_call_cps.ml` diff against `c9a9da1cdaf55e198bf9e34a60218c0bc60eeb89`.

- All eight local predicates retain their original branches and matching rules. Each adds only transparent `TLocated` recursion. Existing fixtures and assertions remain intact.
- Lines 417–426 retain exact unary `PBData` matching and `VByteString _`. The operand guard unwraps only `TLocated`; it cannot mistake a variable, selection, string, integer, or computed byte expression for a literal. Existing recursive search behavior remains unchanged.
- Inline checks cover bare, single, and nested wrappers, with matching and nonmatching nodes. PBData checks cover all nine combinations of node/operand wrapper depth, wrong primitive, wrong arity, and nonliteral payloads.
- No shared walker, production changes, or assertion weakening appears in the diff.

The assertions at lines 6720–6724 and their eight counterparts verify production root wrappers and filenames. They do **not** guard future removal of only an inner operand wrapper. This is a nonblocking coverage limit for this test-only proposal; a second walker is unnecessary. Saved native evidence explicitly shows the actual PBData operand as `TLocated(...:24:8-25:41, TValue(VByteString "owner"))`.

Verification inspected: baseline **9 failures / 115**, proposal **115 / 115 passing**. `cmp` confirmed the reviewed file matches the native-tested `proposed.ml`; `git diff --check` passed. I ran no builds or test executables and made no edits.
