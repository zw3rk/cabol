pragma Target (Midnight_ZKIR_V1);
validator Counter is
  Ledger Enabled : Boolean := False;
  Argument Flag : Boolean;
begin
  Require (Flag);
  Write (Enabled, Flag);
  return;
end Counter;
