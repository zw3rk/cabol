# WO GEN-2 PasCard

ACL: `src/pascard` `test/pascard` `examples/pascard`

## Do now

`canonical_v2.ml` `fc05_datum_index` / `fc06_datum_index` map English
spellings to frozen vault/HTLC slots. Replace that.

1. Parse a v2 record type, e.g.

   ```
   type VaultDatum record
     beneficiary: PaymentKeyHash;
     custodian: PaymentKeyHash;
     deadline: Integer;
     minimum: Integer;
   end;
   ```

   (Pascal-shaped tokens already include `RECORD` / `END`.)

2. `Datum.<field>` index = that record’s declaration order. Unknown field
   → located error. Do not consult a beneficiary/custodian table.

3. If `Datum.*` is used and **no** record is declared, fail closed
   (“declare a record for datum fields”). Do not infer a vault ABI.

4. Add the record to in-ACL vault examples that still use
   `Datum.beneficiary` so they keep Constr 0 `[ben; cust; deadline; min]`.
   `examples/family` is **out of ACL** — leave a one-line note in the
   commit body; the controller will add the same record there.

5. Test a **different** record (`owner`, `guardian`, `unlock`, `floor`)
   with Go/Stop (or Claim/Cancel) arms: owner is index 0, guardian 1, etc.

## Tests

- − `Datum.owner` without a record → error, no vault residual.
- + `type Box record owner: PaymentKeyHash; unlock: Integer; end;` +
  `SignedBy(Datum.owner)` + validity on `Datum.unlock` compiles; eval
  uses Constr 0 `[ownerBytes; unlockInt]`.
- + vault example with declared four-field record still evals as today.
- − `Datum.missing` on a declared record → located unknown-field.

Focused dune tests + commit.
