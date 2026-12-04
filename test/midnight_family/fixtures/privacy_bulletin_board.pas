program PrivacyBulletinBoard;
target MidnightZkirV1;

const BoardDomain = "bboard:pk:";

ledger boardStatus: Boolean := False;
ledger currentMessage: Bytes64 := ZeroBytes64;
ledger authorKey: Bytes32 := ZeroBytes32;

witness secretKey: Bytes32;

circuit post;
params passingMessage: Bytes64;
var derivedKey: Bytes32;
begin
  require(boardStatus = False);
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  MidnightV1.write(boardStatus, True) with disclosure;
  MidnightV1.write(currentMessage, passingMessage) with disclosure;
  MidnightV1.write(authorKey, derivedKey) with disclosure;
  return unit
end;

circuit clear;
var derivedKey: Bytes32;
begin
  require(boardStatus = True);
  secretKey := MidnightV1.getLocalWitness();
  derivedKey := PersistentHash(BoardDomain, secretKey);
  require(derivedKey = authorKey);
  MidnightV1.write(boardStatus, False) with disclosure;
  MidnightV1.write(currentMessage, ZeroBytes64) with disclosure;
  MidnightV1.write(authorKey, ZeroBytes32) with disclosure;
  return unit
end.
