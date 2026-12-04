program TreasuryLedger;
target MidnightZkirV1;
ledger cashbook: Map<Bytes32, Uint64>;
circuit storeCredit;
params ownerKey: Bytes32; credit: Uint64;
begin
  MidnightV1.insert(cashbook, ownerKey, credit) with disclosure;
  return MidnightV1.read(cashbook, ownerKey)
end;
circuit fetchCredit;
params ownerKey: Bytes32;
begin
  return MidnightV1.read(cashbook, ownerKey)
end.
