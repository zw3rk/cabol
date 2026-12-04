# WO GEN-2 AdaBasic

ACL: `src/adabasic` `test/adabasic` `examples/adabasic`

CONTEXT `WITH DATUM AS Record` already walks `record.fields` in
declaration order (`basic_context_residual.ml` `nest_datum_fields`).
GEN-2 **proves** that and removes any remaining English field maps.

## Do now

1. A `TYPE Box AS RECORD` with fields `Owner AS PaymentKeyHash`,
   `Unlock AS PosixTime` (not beneficiary/deadline) + `WITH DATUM AS Box`
   + `REQUIRE TRANSACTION_SIGNED_BY(Owner)` must compile. Field 0 is
   Owner, field 1 is Unlock.
2. Do not require field spellings beneficiary/custodian/deadline/minimum
   on the CONTEXT path.
3. Legacy `DATUM TYPE` line-scanner KEYHASH=0 TIME=1 vesting map
   (`residual_sc_surface.ml`) must not be the public `compile` owner for
   a CONTRACT CONTEXT program. CONTRACT CONTEXT uses the record.
4. Reject strings may say the field’s source name, not “vault
   beneficiary”.

## Tests

- − `TYPE Box AS RECORD` / Owner / Unlock / CONTEXT WITH DATUM AS Box /
  SignedBy(Owner) → artifacts; eval Constr 0 `[owner; unlock]`.
- + existing `TYPE VaultDatum AS RECORD` family-shaped tests still pass.
- − unknown field `Nope` still errors.

Focused dune tests + commit.
