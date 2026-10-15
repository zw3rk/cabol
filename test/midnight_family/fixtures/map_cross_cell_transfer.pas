program MapCrossCellTransfer;
target MidnightZkirV1;
ledger balances: Map<Bytes32, Uint64>;
ledger reserves: Map<Bytes32, Uint64>;
circuit SeedBalance;
params AccountKey: Bytes32; Amount: Uint64;
begin
  MidnightV1.insert(balances, AccountKey, Amount) with disclosure;
  return MidnightV1.read(balances, AccountKey)
end;
circuit SeedReserve;
params AccountKey: Bytes32; Amount: Uint64;
begin
  MidnightV1.insert(reserves, AccountKey, Amount) with disclosure;
  return MidnightV1.read(reserves, AccountKey)
end;
circuit ReadBalance;
params AccountKey: Bytes32;
begin
  return MidnightV1.read(balances, AccountKey)
end;
circuit ReadReserve;
params AccountKey: Bytes32;
begin
  return MidnightV1.read(reserves, AccountKey)
end;
circuit MoveToReserve;
params AccountKey: Bytes32; Amount: Uint64;
begin
  MidnightV1.debit(balances, AccountKey, Amount) with disclosure;
  MidnightV1.credit(reserves, AccountKey, Amount) with disclosure;
  return MidnightV1.read(reserves, AccountKey)
end.
