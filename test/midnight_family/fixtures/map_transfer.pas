program MapTransfer;
target MidnightZkirV1;
ledger Balances: Map<Bytes32, Uint64>;
circuit SeedAccount;
params AccountKey: Bytes32; Amount: Uint64;
begin
  MidnightV1.insert(Balances, AccountKey, Amount) with disclosure;
  return MidnightV1.read(Balances, AccountKey)
end;
circuit Transfer;
params SourceKey: Bytes32; TargetKey: Bytes32; TransferAmount: Uint64;
begin
  require SourceKey <> TargetKey;
  MidnightV1.debit(Balances, SourceKey, TransferAmount) with disclosure;
  MidnightV1.credit(Balances, TargetKey, TransferAmount) with disclosure;
  return MidnightV1.read(Balances, TargetKey)
end;
circuit ReadBalance;
params AccountKey: Bytes32;
begin
  return MidnightV1.read(Balances, AccountKey)
end.
