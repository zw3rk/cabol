/* CABOL family dialect highlighter. Used by the static language pages
   and by the generated portfolio (CabolHighlight.highlightBlock). */
(function (global) {
  const keywords = {
    pascard: [
      "program", "params", "param", "purpose", "spending", "minting",
      "certifying", "rewarding", "voting", "proposing", "type", "const",
      "set", "of", "max", "begin", "end", "case", "when", "otherwise",
      "end-case", "require", "accept", "reject", "and", "if", "then",
      "else", "let", "redeemer", "schema", "variant", "record", "function",
      "bound", "list", "threshold", "present", "Context", "Tx", "Validity",
      "SignedBy", "StartsAtOrAfter", "ValuePaidToAtLeast", "SignerCountAtLeast",
      "Signatories", "CountUnique", "bounded", "in", "Claim", "Cancel",
      "require-eq", "require-lt", "require-le", "require-gt", "require-ge",
      "require-ne", "require-between", "require-and", "require-len",
      "lovelace-leq"
    ],
    adabasic: [
      "CONTRACT", "TARGET", "TYPE", "AS", "LIST", "OF", "MAX", "VALIDATOR",
      "SPENDING", "MINTING", "PARAMETER", "DIM", "FOR", "EACH", "IN",
      "TRANSACTION", "OUTPUTS", "UP", "TO", "IF", "THEN", "ELSE", "END",
      "NEXT", "REQUIRE", "ACCEPT", "REJECT", "SUM", "INTO", "TRUE",
      "PROGRAM", "RESIDUAL", "SC.OUTPUTS", "TX_OUTPUTS", "MAP", "INT",
      "BOOL", "STRING", "TO", "SIGNER_PRESENT", "VALIDITY_STARTS_AT_OR_AFTER",
      "TRANSACTION_SIGNED_BY", "TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER",
      "OUTPUT_PAID_TO", "MAP_SUM", "MAP_LOOKUP", "SC_OUTPUTS_SUM"
    ],
    karda: [
      "authorized", "signed", "flags", "count", "ok", "require",
      "unlocked", "enough", "matches", "selected", "paid", "credentials",
      "ASSERT", "SIGNERS", "IN", "VALID-LOWER", "PAID-TO",
      "tx.signatories", "tx.validity.from", "tx.outputs.address",
      "tx.outputs.value", "datum.beneficiary", "datum.custodian",
      "datum.deadline", "datum.amount", "redeemer.action"
    ],
    cardalog: [
      "pred", "is", "nondet", "semidet", "det", "FACT", "RULE", "THRESHOLD",
      "FORBID", "EXPLAIN", "COLUMN", "PREDICATE", "tx_signatory",
      "tx_validity_lower", "tx_output", "tx_redeemer_int",
      "authorized_signer", "present", "threshold_met"
    ],
    cabol: [
      "IDENTIFICATION", "DIVISION", "ENVIRONMENT", "DATA", "WORKING-STORAGE",
      "LINKAGE", "PROCEDURE", "CONFIGURATION", "SECTION", "CONTRACT-ID",
      "SCRIPT-PURPOSE", "SPENDING", "MINTING", "CERTIFYING", "REWARDING",
      "VOTING", "PROPOSING", "COMPILER-TARGET", "CARDANO-UPLC-V3",
      "SCRIPT-CONTEXT", "SCRIPT-INFO", "SCRIPT-TRANSACTION", "VALIDATE",
      "SIGNATURE", "TIME-RANGE", "ACCEPT", "REJECT", "BECAUSE", "MOVE",
      "SET", "IF", "NOT", "END-IF", "PIC", "VALUE", "FILLER", "FIELD-INDEX",
      "OCCURS", "TIMES", "USAGE", "COMP-5", "AUTHOR", "DATE-WRITTEN",
      "MAIN-LOGIC", "END", "CONTRACT", "OF", "IS", "AFTER", "BEFORE"
    ]
  };

  const comments = {
    pascard: ["#", "(*"],
    adabasic: ["'", "*"],
    karda: ["%", "#"],
    cardalog: ["%", "#"],
    cabol: ["*"]
  };

  function escapeHtml(text) {
    return text
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;");
  }

  function escapeRegExp(string) {
    return string.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  }

  function isCommentLine(trimmed, language) {
    const chars = comments[language] || ["#"];
    return chars.some((c) => trimmed.startsWith(c));
  }

  function highlightLine(line, language) {
    const langKeywords = (keywords[language] || []).slice().sort((a, b) => b.length - a.length);
    let escaped = escapeHtml(line);
    escaped = escaped.replace(/"([^"\\]|\\.)*"/g, '<span class="syntax-string">$&</span>');
    escaped = escaped.replace(/\b\d+(?:\.\d+)?\b/g, '<span class="syntax-number">$&</span>');
    for (const keyword of langKeywords) {
      const pattern = keyword.includes(".")
        ? escapeRegExp(keyword)
        : `\\b${escapeRegExp(keyword)}\\b`;
      const flags = (language === "adabasic" || language === "cabol") ? "gi" : "g";
      escaped = escaped.replace(new RegExp(pattern, flags), (match, offset, whole) => {
        const before = whole.slice(0, offset);
        if (before.lastIndexOf("<span") > before.lastIndexOf("</span>")) return match;
        return `<span class="syntax-keyword">${match}</span>`;
      });
    }
    if (language === "cardalog") {
      escaped = escaped.replace(/(:-)/g, '<span class="syntax-keyword">$1</span>');
    }
    return escaped;
  }

  function highlight(code, language) {
    const chars = comments[language] || ["#"];
    return code.split("\n").map((line) => {
      const trimmed = line.trimStart();
      if (isCommentLine(trimmed, language)) {
        return `<span class="syntax-comment">${escapeHtml(line)}</span>`;
      }
      for (const c of chars) {
        const idx = line.indexOf(" " + c);
        if (c.length === 1 && idx !== -1 && !line.slice(0, idx).includes('"')) {
          return highlightLine(line.slice(0, idx), language)
            + `<span class="syntax-comment">${escapeHtml(line.slice(idx))}</span>`;
        }
      }
      return highlightLine(line, language);
    }).join("\n");
  }

  function highlightBlock(block) {
    if (!block || block.dataset.highlighted === "true") return;
    const cls = Array.from(block.classList).find((c) => c.startsWith("language-"));
    if (!cls) return;
    const language = cls.replace("language-", "");
    block.innerHTML = highlight(block.textContent, language);
    block.dataset.highlighted = "true";
  }

  function highlightAll(root) {
    const scope = root || document;
    scope.querySelectorAll("pre code[class*='language-']").forEach(highlightBlock);
  }

  document.addEventListener("DOMContentLoaded", function () {
    highlightAll();
  });

  global.CabolHighlight = { highlight, highlightBlock, highlightAll };
})(window);
