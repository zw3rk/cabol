# WO CardaLog W14 — CLOG-4/6/7 close

**Lane:** cardalog · ACL: `src/cardalog` `test/cardalog` · `make test-cardalog`

## Deliverable

### 1. CLOG-4 stratified negation bar

Host already has stratified NAF. Ship residual that encodes **two-stratum** decision:
- stratum 0: residual sum of allow bag
- stratum 1: residual null-check forbid bag (NAF)
- document as residual stratified stand-in (not full multi-stratum engine)

If already present as residual NAF: add witness field tests + AUDIT note that dossier CLOG-4 is met by host stratified + residual NAF (not unbounded Prolog).

### 2. CLOG-6 CLI

Add `src/cardalog/cardalog_main.ml` + dune public_name `cardalog`:

```text
cardalog explain FILE
cardalog compile FILE   # residual path if present
cardalog version
```

Tests invoke CLI or same public APIs.

### 3. CLOG-7 freeze as audit pack

AUDIT-FREEZE with version + "external review: candidate ready" + checklist. Full external sign-off not required if freeze-candidate is dossier bar.

### 4. Report

Which of CLOG-4/6/7 meet full bar. Commit `cardalog(W14): …`.

## Verify

`make test-cardalog`
