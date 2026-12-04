program BoundedVector;
target MidnightZkirV1;
ledger counter: Uint64 := 0;
circuit setFirst;
params values: Vector<Uint64, 2>;
begin
  MidnightV1.write(counter, values[1]) with disclosure;
  return counter
end;
circuit setSecond;
params values: Vector<Uint64, 2>;
begin
  MidnightV1.write(counter, values[2]) with disclosure;
  return counter
end;
circuit setFirstDirectReturn;
params values: Vector<Uint64, 2>;
begin
  MidnightV1.write(counter, values[1]) with disclosure;
  return values[1]
end;
circuit setFirstReturnLedger;
params values: Vector<Uint64, 2>;
begin
  MidnightV1.write(counter, values[1]) with disclosure;
  return counter
end;
circuit readCounter;
params;
begin
  return counter
end;
EndProgram.
