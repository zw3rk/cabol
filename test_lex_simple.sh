#!/bin/bash
cd /Users/angerman/Projects/zw3rk/cabol
echo "   05 AMOUNT PIC 9(18)." > test_line.cabol
dune exec src/parser/test_lexer.exe test_line.cabol
rm test_line.cabol