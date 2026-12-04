program MapPrivateCrossCellTransfer;
target MidnightZkirV1;
const DomainSeparator = "bboard:pk:";
ledger Balances: Map<Bytes32, Uint64>;
ledger Reserves: Map<Bytes32, Uint64>;
witness SecretKey: Bytes32;
circuit SeedBalance;
params AccountKey: Bytes32; Amount: Uint64;
begin
  MidnightV1.insert(Balances, AccountKey, Amount) with disclosure;
  return MidnightV1.read(Balances, AccountKey)
end;
circuit SeedReserve;
params AccountKey: Bytes32; Amount: Uint64;
begin
  MidnightV1.insert(Reserves, AccountKey, Amount) with disclosure;
  return MidnightV1.read(Reserves, AccountKey)
end;
circuit ReadBalance;
params AccountKey: Bytes32;
begin
  return MidnightV1.read(Balances, AccountKey)
end;
circuit ReadReserve;
params AccountKey: Bytes32;
begin
  return MidnightV1.read(Reserves, AccountKey)
end;
circuit MoveToReserve;
params OwnerKey: Bytes32; MoveAmount: Uint64;
var DerivedKey: Bytes32;
begin
  SecretKey := MidnightV1.getLocalWitness();
  DerivedKey := PersistentHash(DomainSeparator, SecretKey);
  require DerivedKey = OwnerKey;
  MidnightV1.debit(Balances, OwnerKey, MoveAmount) with disclosure;
  MidnightV1.credit(Reserves, OwnerKey, MoveAmount) with disclosure;
  return MidnightV1.read(Reserves, OwnerKey)
end.
