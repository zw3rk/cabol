document.addEventListener('DOMContentLoaded', function () {
  const codeBlocks = document.querySelectorAll('pre code.language-pascard, pre code.language-adabasic, pre code.language-karda, pre code.language-cardalog, pre code.language-cabol');

  const keywords = {
    pascard: [
      'program', 'params', 'purpose', 'spending', 'minting', 'certifying',
      'rewarding', 'voting', 'proposing', 'let', 'redeemer', 'schema',
      'require-eq', 'require-lt', 'require-le', 'require-gt', 'require-ge',
      'require-ne', 'require-between', 'require-and', 'require-len',
      'lovelace-leq', 'accept', 'reject', 'and', 'if', 'case', 'when',
      'otherwise', 'end-case', 'type', 'variant', 'record', 'function',
      'end-function', 'bound', 'list', 'threshold', 'of', 'present'
    ],
    adabasic: [
      'PROGRAM', 'DIM', 'AS', 'INT', 'BOOL', 'MAP', 'OF', 'STRING', 'TO',
      'TX_OUTPUTS', 'REQUIRE', 'ACCEPT', 'REJECT', 'FOR', 'EACH', 'RESIDUAL',
      'IN', 'SC.OUTPUTS', 'THEN', 'ELSE', 'END', 'IF', 'EVALUATE', 'WHEN',
      'OTHER', 'TYPE', 'ENUM', 'CONST', 'MAP_SUM', 'MAP_LOOKUP',
      'SC_OUTPUTS_SUM'
    ],
    karda: [
      'TABLE', 'ROW', 'THRESHOLD', 'GROUP', 'ASSERT', 'SIGNERS', 'IN',
      'VALID-LOWER', 'PAID-TO', 'authorized', 'signed', 'flags', 'count',
      'ok', 'require', 'tx.signatories'
    ],
    cardalog: ['FACT', 'RULE', 'THRESHOLD', 'FORBID', 'EXPLAIN', 'COLUMN', 'PREDICATE'],
    cabol: [
      'IDENTIFICATION', 'DIVISION', 'ENVIRONMENT', 'DATA', 'WORKING-STORAGE',
      'LINKAGE', 'PROCEDURE', 'CONFIGURATION', 'SECTION', 'CONTRACT-ID',
      'SCRIPT-PURPOSE', 'SPENDING', 'MINTING', 'REQUIRE', 'ACCEPT', 'REJECT',
      'BECAUSE', 'MOVE', 'SET', 'IF', 'NOT', 'END-IF', 'PIC', 'VALUE',
      'COMPILER-TARGET', 'MAIN-LOGIC', 'AUTHOR', 'DATE-WRITTEN'
    ]
  };

  function escapeHtml(text) {
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
  }

  function getCommentChars(language) {
    if (language === 'pascard' || language === 'karda') {
      return ['#'];
    }
    if (language === 'adabasic' || language === 'cardalog' || language === 'cabol') {
      return ['*', '#'];
    }
    return ['#'];
  }

  function highlight(code, language) {
    const langKeywords = keywords[language] || [];
    const commentChars = getCommentChars(language);
    const commentRegex = new RegExp(
      commentChars.map(c => (c === '#' ? '(#.*?$)' : '(\\*.*?$)')).join('|'),
      'g'
    );
    
    // Split code into lines, try to highlight lines individually
    const lines = code.split('\n');
    
    return lines.map(line => {
      // Check if line is a comment (starts with comment char)
      const trimmed = line.trim();
      for (const c of commentChars) {
        if (trimmed.startsWith(c)) {
          return `<span class="syntax-comment">${escapeHtml(line)}</span>`;
        }
      }
      
      // Check if line contains comment mid-line
      let hasComment = false;
      for (const c of commentChars) {
        const idx = line.indexOf(c);
        if (idx !== -1 && (c === '#' || c === '*')) {
          // Only mid-line if not in string
          const before = line.slice(0, idx);
          if (!before.includes('"')) {
            hasComment = true;
            const beforeHtml = highlightLine(before, langKeywords);
            const commentHtml = `<span class="syntax-comment">${escapeHtml(line.slice(idx))}</span>`;
            return beforeHtml + commentHtml;
          }
        }
      }
      
      if (!hasComment) {
        return highlightLine(line, langKeywords);
      }
      
      return highlightLine(line, langKeywords);
    }).join('\n');
  }

  function highlightLine(line, langKeywords) {
    // Escape HTML
    let escaped = escapeHtml(line);
    
    // Highlight comments (already handled by line splitting)
    
    // Highlight numbers
    escaped = escaped.replace(/(\b\d+(?:\.\d+)?\b)/g, '<span class="syntax-number">$1</span>');
    
    // Highlight keywords
    for (const keyword of langKeywords) {
      const regex = new RegExp(`\\b${escapeRegExp(keyword)}\\b`, 'g');
      escaped = escaped.replace(regex, `<span class="syntax-keyword">${keyword}</span>`);
    }
    
    return escaped;
  }

  function escapeRegExp(string) {
    return string.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  }

  codeBlocks.forEach(block => {
    const language = Array.from(block.classList)
      .find(cls => cls.startsWith('language-'))
      .replace('language-', '');
    
    const originalCode = block.textContent;
    
    // Check if already processed
    if (block.dataset.highlighted === 'true') return;
    
    const highlighted = highlight(originalCode, language);
    block.innerHTML = highlighted;
    block.dataset.highlighted = 'true';
  });
});
