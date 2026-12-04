program BalanceLedger;
target MidnightZkirV1;
ledger balances: Map<Bytes32, Uint64>;
circuit insertAndRead;
params accountKey: Bytes32; newBalance: Uint64;
begin
  MidnightV1.insert(balances, accountKey, newBalance) with disclosure;
  return MidnightV1.read(balances, accountKey)
end;
circuit readBalance;
params accountKey: Bytes32;
begin
  return MidnightV1.read(balances, accountKey)
end.
