# WO GEN-2 Karda

ACL: `src/karda` `test/karda` `examples/karda`

`family_policy_impl` only recognises `datum.beneficiary` and
`datum.deadline`. `compile_family_datum_bound_impl` always reads field 0
then field 1.

## Do now

1. Recognise `datum.<field>` in `tx.signatories` for **any** field name
   (bytes/PKH). Recognise `tx.validity.from >= datum.<field>` for any
   int field.
2. Constr 0 field index = first unique `datum.<name>` in the program
   (or a declared record if one exists). Typical
   `datum.beneficiary` then `datum.deadline` stays 0 then 1.
3. `datum.owner` then `datum.unlock` compiles as fields 0 and 1. Do not
   require the English names beneficiary/deadline.
4. Keep fail-closed on unknown projections. Do not map unknown actions
   to tag 0.

## Tests

- − `owner: datum\`owner in tx\`signatories` + `unlocked: tx\`validity\`from >= datum\`unlock` compiles; eval Constr 0 `[ownerBytes; unlockInt]`.
- + existing datum.beneficiary / datum.deadline examples still compile
  (first-use 0/1).
- − `datum.missing` still fail-closes.

Focused dune tests + commit.
