# WORK ORDER — Lane V-K (karda checked value views)

Stage W1 (P0). Worktree `/Users/angerman/Projects/zw3rk/cabol-vk-gap01`,
branch `family/vk-gap01`, branch point `15406823b` (diff base for pre-existing breakage: `28895d532`).
Common laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

Close the karda half of the **value/multi-asset access** gap class
(gap-closure census `../census-stage0.json`: karda 57 limitation-bullet hits; KRD-15(5)/(6) register
rows "ledger traversal views — pre-lock only"). Give the locked karda
surface sanctioned checked TxInfo value views in the `tx[…]` idiom.

## Design constraints (controller-set)

1. **Style**: the locked surface's context access is the checked view
   `tx[`validity;`from]` — backtick-keyed, checked at access, rejecting
   infinite/malformed bounds. New value views are the same shape:
   `tx[`<domain>;`<key>…]` returning an integer comparable with the
   attested comparison set, consumable in `require`. Backtick keys
   lowercase; no new glyph/Unicode syntax (KRD-13), no table algebra
   (KRD-13), no loops (outside the KRD-15 preamble's sanctioned set).
2. **Minimum view set** (semantics fixed; key spellings to fit the
   register):
   - output-side sums: total lovelace / total (cs,tn) paid across tx
     outputs to a given party (pubkey or the running script), e.g.
     `tx[`outputs;`lovelace-at`script]`,
     `tx[`outputs;`asset-at(script; cs; tn)]` — exact key grammar yours
     to design consistently; document it fully;
   - input-side sums: same two over tx inputs;
   - mint-side: (cs,tn) minted quantity (`tx[`mint;`asset(cs; tn)]`);
   - presence/count: number of outputs at the running script
     (bounded), existence of an asset anywhere in outputs.
3. **Comparisons**: only the attested operator set may consume the views
   (arithmetic beyond the KRD-15 preamble's attested operator set stays
closed; that is lane M-*). The
   views themselves are reads, not folds exposed to user code.
4. **Own-script identity**: views keyed "at script" need the running
   script's credential. If karda's surface machinery lacks it, ship the
   pubkey-keyed variants and record the own-script dependency as a
   finding (lane I-* substrate will unblock) — never approximate an
   identity.
5. **Fail-closed**: malformed value structure rejects at access (mirror
   the validity view's rejection of infinite bounds); absent asset = 0.
6. **Route reality**: karda's `check` rejects the locked fixture today.
   New views must check additively — mirror how `tx[`validity;`from]` is
   implemented (grep `src/karda` for `validity`).

## ACL (write only)

- `src/karda/`
- `test/karda/`
- `lode/language-family/gap-closure-2026-10-03/lanes/VK-REPORT.md`

## Exemplars to study first

- `grep -rn "validity" src/karda/*.ml | head` — the checked-view machinery
  (family_policy / surface modules).
- `test/karda/` existing check tests; the audit goldens for structure.
- `lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
  KRD-15 register + KRD-05/KRD-06 (view law).

## Definition of done

Per COMMON-LAWS plus: each view has (a) a check-positive test on a minimal
module file (locked four-part skeleton), (b) a semantic test asserting the
lowered structure on a concrete case, (c) a located diagnostic test for a
malformed key/structure. REGISTER PROPOSAL amends KRD-15(5)/(6) with the
sanctioned view list. Do NOT edit register files yourself.
