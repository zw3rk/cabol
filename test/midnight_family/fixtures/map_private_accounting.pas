program PrivateBalance;
target MidnightZkirV1;
const BoardDomain = "bboard:pk:";
ledger balances: Map<Bytes32, Uint64>;
witness secretKey: Bytes32;
circuit initialize;
params accountKey: Bytes32; amount: Uint64;
begin
  MidnightV1.insert(balances, accountKey, amount) with disclosure;
  return MidnightV1.read(balances, accountKey)
end;
circuit debit;
params accountKey: Bytes32; amount: Uint64;
var derivedKey: Bytes32;
begin
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  require derivedKey = accountKey;
  MidnightV1.debit(balances, accountKey, amount) with disclosure;
  return MidnightV1.read(balances, accountKey)
end;
circuit readBalance;
params accountKey: Bytes32;
begin
  return MidnightV1.read(balances, accountKey)
end.
