// Copyright 2026 Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
// SPDX-License-Identifier: Apache-2.0
//
// Syntax tokens for the five contract languages. The review page loads this
// file with a script tag; the node tests load it with require().
//
// tokenize(language, text) returns ordered, non-overlapping tokens
// { s, e, kind } with UTF-16 offsets and kind one of:
//   com  comment      str  string      num  number
//   kw   keyword      sym  symbol or logic variable
// Text between tokens is plain. This is a reading aid, not a parser: it
// follows each lexer's comment and string rules and a keyword list.
"use strict";

const words = list => new Set(list.split(/\s+/).filter(Boolean));
const upper = word => word.toUpperCase();
const lower = word => word.toLowerCase();
const same = word => word;

const SYNTAX = {
  // A line whose first character is `*` is a comment; `*>` starts one anywhere.
  cabol: {
    pattern: /(?<com>^[ \t]*\*.*$|\*>.*$)|(?<str>[xX]?"[^"\n]*"|'[^'\n]*')|(?<word>[A-Za-z][A-Za-z0-9]*(?:-[A-Za-z0-9]+)*)|(?<num>\d+(?:\.\d+)?)/gm,
    fold: upper,
    keywords: words(`
      ACCEPT ACCEPTS ADD AFTER ALL AND ANY ASSERT ASSET ASSIGN ASSUME AT AUTHOR BECAUSE BEFORE
      BINARY BLASTER BY BYTESTRING CALL CERTIFYING CODE COMP-5 COMPILER-TARGET COMPUTATIONAL-X
      COMPUTE CONFIGURATION CONSTR CONTAINING CONTAINS CONTINUE CONTINUING CONTRACT CONTRACT-HASH
      CONTRACT-ID COPY CORR CORRESPONDING COUNT DATA DATE-WRITTEN DECIMAL-POINT DELIMITED DISCLOSE
      DISCLOSURE DISPLAY DIVISION DYNAMIC EACH ELSE ELSIF END END-ADD END-COMPUTE END-EVALUATE
      END-FOR END-IF END-PERFORM END-SEARCH END-STRING END-SUBTRACT END-THEOREM END-UNSTRING
      ENTRY-POINT ENVIRONMENT EQUAL ERROR EVALUATE EXIT EXIT-CIRCUIT FALSE FIELD-INDEX FILLER FIRST
      FOR FROM FUNCTION GOBACK GO-BACK GREATER IDENTIFICATION IF IN INDEXED INSPECT INTEGER INTO IS
      LEADING LEAST LEDGER-STORAGE LENGTH LESS LINKAGE LOW-VALUES MAP-OF MATCHES MATCHING MINTING
      MOD MOVE NOT OCCURS OCTET-VECTOR OF OMITTED ON OPTIONAL OR OTHER OUTPUT PARAGRAPH PARAMETER
      PERFORM PIC PICTURE PROCEDURE PROPOSING REDEFINES REJECT REJECT-TRANSACTION REPLACING
      RETURNING REWARDING SCRIPT SCRIPT-PURPOSE SEARCH SECTION SELECT SET SIGNATURE SIGNATURES SIZE
      SPACE SPACES SPECIAL-NAMES SPENDING STRING SUBTRACT TAG TALLYING THAN THEN THEOREM THROUGH
      THRU TIMES TO TRUE UNSTRING UNTIL USAGE USING VALIDATE VALUE VARYING VERIFICATION VERSION
      VOTING WHEN WHERE WITH WITNESS-STORAGE WORKING-STORAGE ZERO ZEROES ZEROS ZK-FIELD-ELEMENT`),
  },
  // Comments: (* … *), { … }, // … and # … (src/pascard/lexer.mll).
  pascard: {
    pattern: /(?<com>\(\*[\s\S]*?\*\)|\{[^}]*\}|\/\/.*$|#.*$)|(?<str>"[^"\n]*"|'[^'\n]*')|(?<word>[A-Za-z_][A-Za-z0-9_]*)|(?<num>\d+)/gm,
    fold: lower,
    keywords: words(`
      accept and as begin bounded call case certifying const div do else end function if in max
      minting mod not of or params plutus program proposing purpose record reject require
      rewarding set spending then type uses var voting with`),
  },
  // Comments start with an apostrophe or the word REM; "" escapes a quote.
  adabasic: {
    pattern: /(?<com>'.*$|(?<![A-Za-z0-9_])[Rr][Ee][Mm](?![A-Za-z0-9_]).*$)|(?<str>"(?:[^"\n]|"")*")|(?<word>[A-Za-z_][A-Za-z0-9_]*)|(?<num>\d+)/gm,
    fold: upper,
    keywords: words(`
      ACCEPT AND AS CASE CERTIFYING COMPUTE CONST CONSTR CONTEXT CONTRACT DIM EACH ELSE END ENUM
      FALSE FOR FUNCTION IF IN INTO LET LIST MATCH MAX MINTING MOD NEXT NOT OF OR OTHER PARAMETER
      PROPOSING RECORD REJECT REQUIRE RETURN REWARDING SELECT SPENDING STEP SUM TARGET THEN TO TRUE
      TYPE UP USES VALIDATOR VOTING WHEN WITH`),
  },
  // `/` (locked surface) and `%` (older surface) start a comment at the start
  // of a line or after a space, so the reduction `+/` is not a comment.
  karda: {
    pattern: /(?<com>(?<=^|[ \t])[/%].*$)|(?<str>"[^"\n]*")|(?<sym>`[A-Za-z_][A-Za-z0-9_]*)|(?<num>\d+b?\b)|(?<word>[A-Za-z_][A-Za-z0-9_]*)/gm,
    fold: same,
    keywords: words("imports in on other plutus purpose reject require where"),
  },
  // `%` starts a comment. Names that start with a capital or `_` are variables.
  cardalog: {
    pattern: /(?<com>%.*$)|(?<str>"[^"\n]*"|'[^'\n]*')|(?<sym>\b[A-Z_][A-Za-z0-9_]*)|(?<word>[a-z][A-Za-z0-9_]*)|(?<num>\d+)/gm,
    fold: same,
    keywords: words(`
      argument bag count det determinism div export_validator in is mod module mul multi nondet
      not out plutus pred predicate semidet sum traversal_bound use_module`),
  },
};

function tokenize(language, text) {
  const syntax = SYNTAX[language];
  if (!syntax) return [];
  const tokens = [];
  for (const match of text.matchAll(syntax.pattern)) {
    const { com, str, num, sym } = match.groups;
    const kind = com !== undefined ? "com" : str !== undefined ? "str"
      : num !== undefined ? "num" : sym !== undefined ? "sym"
      : syntax.keywords.has(syntax.fold(match[0])) ? "kw" : null;
    if (kind) tokens.push({ s: match.index, e: match.index + match[0].length, kind });
  }
  return tokens;
}

if (typeof module !== "undefined") module.exports = { tokenize };
