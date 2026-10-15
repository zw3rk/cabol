program BalanceMap;
target MidnightZkirV1;
ledger balances: Map<Bytes32, Uint64>;
circuit initialize;
params accountKey: Bytes32; amount: Uint64;
begin
  MidnightV1.insert(balances, accountKey, amount) with disclosure;
  return MidnightV1.read(balances, accountKey)
end;
circuit credit;
params accountKey: Bytes32; amount: Uint64;
begin
  MidnightV1.credit(balances, accountKey, amount) with disclosure;
  return MidnightV1.read(balances, accountKey)
end;
circuit debit;
params accountKey: Bytes32; amount: Uint64;
begin
  MidnightV1.debit(balances, accountKey, amount) with disclosure;
  return MidnightV1.read(balances, accountKey)
end;
circuit readBalance;
params accountKey: Bytes32;
begin
  return MidnightV1.read(balances, accountKey)
end.
