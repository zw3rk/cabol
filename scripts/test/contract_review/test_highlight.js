// Copyright 2026 Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
// SPDX-License-Identifier: Apache-2.0
//
// Tests for scripts/contract_review/highlight.js.
// Run: node --test scripts/test/contract_review/test_highlight.js
"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const { tokenize } = require("../../contract_review/highlight.js");

// Token texts of one kind, in source order.
const of = (kind, language, text) =>
  tokenize(language, text).filter(t => t.kind === kind).map(t => text.slice(t.s, t.e));

test("tokens are ordered and do not overlap", () => {
  const text = 'program P; (* a\n b *) require Context.Tx.SignedBy("k"); // end\n';
  const tokens = tokenize("pascard", text);
  assert.ok(tokens.length > 3);
  for (let i = 1; i < tokens.length; i++) assert.ok(tokens[i - 1].e <= tokens[i].s);
  for (const t of tokens) assert.ok(t.s < t.e);
});

test("an unknown language has no tokens", () => {
  assert.deepEqual(tokenize("fortran", "PROGRAM X"), []);
});

test("CABOL: star lines and *> are comments", () => {
  const text = [
    "      * A full-line comment with MOVE in it",
    "       MOVE 1 TO BOARD-STATUS.   *> trailing note",
    '           REJECT BECAUSE "seller * not paid"',
  ].join("\n");
  assert.deepEqual(of("com", "cabol", text),
    ["      * A full-line comment with MOVE in it", "*> trailing note"]);
  assert.deepEqual(of("str", "cabol", text), ['"seller * not paid"']);
});

test("CABOL: hyphenated keywords are one token and data names stay plain", () => {
  const text = "           IF WS-NOW >= DEADLINE\n           END-IF.\n       05 HASH-LOCK PIC X(32).";
  assert.deepEqual(of("kw", "cabol", text), ["IF", "END-IF", "PIC"]);
  assert.deepEqual(of("num", "cabol", text), ["05", "32"]);
});

test("CABOL: hex literals are strings", () => {
  assert.deepEqual(of("str", "cabol", '       VALUE x"00ff".'), ['x"00ff"']);
});

test("PasCard: four comment forms, also across lines", () => {
  const text = "(* one\n   two *)\nbegin { three } accept // four\n# five\nend.";
  assert.deepEqual(of("com", "pascard", text),
    ["(* one\n   two *)", "{ three }", "// four", "# five"]);
});

test("PasCard: keywords ignore case and strings hide comment marks", () => {
  const text = 'Begin\n  require Context.Redeemer.Message("a // b");\nEND.';
  assert.deepEqual(of("kw", "pascard", text), ["Begin", "require", "END"]);
  assert.deepEqual(of("com", "pascard", text), []);
  assert.deepEqual(of("str", "pascard", text), ['"a // b"']);
});

test("AdaBasic: apostrophe and REM start comments", () => {
  const text = "REQUIRE X ' the signer\nREM whole line\nDIM REMAINDER AS INT";
  assert.deepEqual(of("com", "adabasic", text), ["' the signer", "REM whole line"]);
  assert.deepEqual(of("kw", "adabasic", text), ["REQUIRE", "DIM", "AS"]);
});

test("AdaBasic: a doubled quote stays inside the string", () => {
  const text = 'REJECT "say ""no"" it\'s fine"';
  assert.deepEqual(of("str", "adabasic", text), ['"say ""no"" it\'s fine"']);
  assert.deepEqual(of("com", "adabasic", text), []);
});

test("Karda: slash comments need a line start or a space before them", () => {
  const text = "/ whole line\npaid: +/ selected\nok: a & b / trailing note";
  assert.deepEqual(of("com", "karda", text), ["/ whole line", "/ trailing note"]);
});

test("Karda: percent comments, symbols, booleans and strings", () => {
  const text = '% pre-lock comment\nrequire["too early";tx[`validity;`from]>=datum`deadline];\n  1b';
  assert.deepEqual(of("com", "karda", text), ["% pre-lock comment"]);
  assert.deepEqual(of("sym", "karda", text), ["`validity", "`from", "`deadline"]);
  assert.deepEqual(of("str", "karda", text), ['"too early"']);
  assert.deepEqual(of("num", "karda", text), ["1b"]);
  assert.deepEqual(of("kw", "karda", text), ["require"]);
});

test("CardaLog: comments, variables, keywords", () => {
  const text = "% rule\npred claim(payment_key_hash::out) is semidet.\n" +
    'claim(Key) :- tx_signer(TxInfo, Key), not blocked(_Any), owner("0ee8").';
  assert.deepEqual(of("com", "cardalog", text), ["% rule"]);
  assert.deepEqual(of("sym", "cardalog", text), ["Key", "TxInfo", "Key", "_Any"]);
  assert.deepEqual(of("kw", "cardalog", text), ["pred", "out", "is", "semidet", "not"]);
  assert.deepEqual(of("str", "cardalog", text), ['"0ee8"']);
});
