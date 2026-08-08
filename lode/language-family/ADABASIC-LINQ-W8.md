# AdaBasic — VB-style 1D LINQ (Wave 8 extension)

**Status:** design accepted for Wave 8 (not yet implemented)  
**Created:** 2026-08-08  
**Authority:** User-forwarded Gemini recommendation; parent goal  
[`GOAL-WAVE8-AUTHENTIC-S3.md`](./GOAL-WAVE8-AUTHENTIC-S3.md)  
**Lane:** `adabasic` only (`cabol-adabasic` / `family/adabasic-dev`)  
**Related:** vault S3 (`W8-001` / `W8-002`); Karda stays K/APL (not SQL)

---

## 1. Why LINQ for AdaBasic (and not SQL for Karda)

| | **AdaBasic LINQ** | **Karda SQL (rejected as primary)** |
|--|-------------------|-------------------------------------|
| Identity | Late Visual Basic / VB.NET query expressions | K/APL is vector/array, not RDBMS |
| Domain | 1D sequences (SC outputs, signers, assets) | Multi-table JOIN / SCHEMA / GROUP BY imply heap |
| Lowering | Syntactic sugar: filter → map → fold | Relational algebra ≠ single residual walk |
| Cost story | Single-pass O(N) UPLC list fold | Dynamic maps/sorts not residual-honest |

**Principle:** VB-style LINQ is a **good fit for AdaBasic** when strictly bounded to **1D sequence operations** that lower to the same residual list machinery already used by `FOR EACH … IN SC.OUTPUTS` / `SC_OUTPUTS_SUM` / address-filtered sum.

---

## 2. Surface sketch (Vault S3 + LINQ)

Illustrative only — must dual-parse / desugar to residual SC + list fold; legacy forms stay green.

```abas
' AdaBasic: Vault Stage S3 with VB-Style LINQ
SCRIPT PURPOSE "SPENDING"

TYPE VaultDatum
    Beneficiary AS STRING
    Custodian   AS STRING
    Deadline    AS LONG
    MinPayout   AS LONG
END TYPE

FUNCTION Main() AS BOOLEAN
    DIM Datum AS VaultDatum
    DIM Action AS STRING
    DIM TotalPaid AS LONG
    
    LET Datum = READ_VAULT_DATUM()
    LET Action = READ_REDEEMER_ACTION()

    SELECT CASE Action
        CASE "CLAIM"
            IF NOT HAS_SIGNER(Datum.Beneficiary) THEN RETURN FALSE
            IF TX_LOWER_BOUND() < Datum.Deadline THEN RETURN FALSE
            
            ' VB-Style LINQ Query Expression
            ' Lowered to a single-pass residual UPLC list fold:
            LET TotalPaid = (FROM o IN SC.Outputs _
                             WHERE o.Address = Datum.Beneficiary _
                             SELECT o.Lovelace).Sum()

            RETURN TotalPaid >= Datum.MinPayout

        CASE "CANCEL"
            RETURN HAS_SIGNER(Datum.Custodian)

        CASE ELSE
            RETURN FALSE
    END SELECT
END FUNCTION

IF Main() THEN ACCEPT ELSE REJECT "vault-validation-failed"
```

Line continuation `_` is optional sugar; same query may be one line.

**Equivalence target (existing residual):**

```text
(FROM o IN SC.Outputs WHERE o.Address = Ben SELECT o.Lovelace).Sum()
  ≋  residual address-filtered valuePaidTo / outputs sum
  ≋  FOR EACH o IN SC.OUTPUTS … with address filter + sum (where already residual)
```

Byte-identical UPLC to the residual sum path is the **product bar** when claimed; until proven, document “same residual node family” not “identical bytes.”

---

## 3. Allowed vs refused (on-chain residual)

### Allowed (linear O(N) residual folds)

| Construct | Residual meaning |
|-----------|------------------|
| `FROM x IN seq` | Bind over residual/host list (SC outputs, signers, …) |
| `WHERE pred` | Linear filter (predicate → residual bool) |
| `SELECT field` / `SELECT expr` | Project field / map before fold |
| `.Sum()` / `.Count()` | Scalar reductions (addInteger / length walk) |
| `.Any(pred)` | Membership / exists (short-circuit preferred if residual supports) |
| Optional trailing aggregate on parenthesized query | Same as `.Sum()` etc. |

### Refused as residual product (parse error or explicit non-residual)

| Construct | Why |
|-----------|-----|
| `JOIN` / multi-sequence nest | Nested loops / Cartesian product cost |
| `GROUP BY` | Dynamic maps / sort |
| `ORDER BY` | On-chain sort |
| Deferred / `IQueryable` / expression trees | Must eager-lower at compile time |
| Dynamic reflection | No residual map |
| Multi-from SQL-style relations | Same as JOIN risk |

Compiler honesty: refused forms must not silently host-fold and stamp `[RESIDUAL-SC]`.

---

## 4. Dual-parse & coexistence

| Form | Status |
|------|--------|
| `FOR EACH o IN SC.OUTPUTS … NEXT o` + `REQUIRE Total >= N` | **Keep** (W6/W7 residual dual-parse) |
| `REQUIRE SC_OUTPUTS_SUM >= N` / `FOR EACH RESIDUAL …` | **Keep** |
| `FROM … IN … WHERE … SELECT …` + `.Sum()` | **Add** (W8 LINQ) → same residual family |
| Host-only teaching `FOR` over constant lists | host-fold label only |

No requirement to delete older sugar.

---

## 5. Wave 8 placement

| ID | Role of LINQ |
|----|----------------|
| **W8-001** | AdaBasic wrappers: `HAS_SIGNER`, `TX_LOWER_BOUND`, `VALUE_PAID_TO` — LINQ is the **preferred** spelling of address-filtered paid sum |
| **W8-002** | Vault S3 demo may use LINQ for claim path paid total |
| **W8-004** | Residual LINQ stamp `[RESIDUAL-SC]`; host-constant query stamp host-fold |
| **W8-003** | **Not** Karda — Karda stays K/APL vectors (`+/`, mask `*`) |

### Suggested sub-IDs (tracking)

| Sub-ID | Title | DoD sketch |
|--------|-------|------------|
| **W8-ABAS-LINQ-001** | Parse `FROM…IN…WHERE…SELECT` | dual-parse → Ast / residual IR |
| **W8-ABAS-LINQ-002** | `.Sum` / `.Count` / `.Any` | residual lower + tests |
| **W8-ABAS-LINQ-003** | SC.Outputs + Address/Lovelace project | maps to residual paid-to / sum |
| **W8-ABAS-LINQ-004** | Refuse JOIN/GROUP BY/ORDER BY | located parse errors |
| **W8-ABAS-LINQ-005** | Vault S3 example uses LINQ | honesty labels + BE-009 |

---

## 6. Non-claims

- Not full VB.NET LINQ / System.Linq.  
- Not deferred execution or expression trees.  
- Not “zero UPLC allocation” without measured artifact size.  
- Not a reason to put SQL on Karda.  

---

## 7. Session log

- 2026-08-08: Gemini/user LINQ recommendation recorded; dual-parse + refuse table; linked to W8 goal/status.
