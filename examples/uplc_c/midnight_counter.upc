#pragma target midnight-zkir-v1
ledger bool enabled = false;
parameter bool flag;
circuit void counter(void) {
  require(flag);
  write(enabled, flag);
  return;
}
