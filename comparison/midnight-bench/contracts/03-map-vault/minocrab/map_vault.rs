// MinoCrab (Rust -> Midnight) reference implementation.
// STATUS: reference_only_toolchain_unavailable -- no minocrab binary was found on
// this host (PATH, /nix/store, /Users/angerman/Projects checked 2026-12-17; see
// ../../manifest.json). This file is NOT compiled or measured by the runner;
// it records the intended MinoCrab semantics for the shared workload.
use std::collections::BTreeMap;
pub struct MapVault { pub balances: BTreeMap<[u8; 32], u64> }
impl MapVault {
  pub fn initialize(&mut self, k: [u8; 32], v: u64) -> u64 { self.balances.insert(disclose(k), disclose(v)); self.balances[&k] }
  pub fn credit(&mut self, k: [u8; 32], v: u64) -> u64 { let n = self.balances[&k] + v; self.balances.insert(disclose(k), disclose(n)); n }
  pub fn debit(&mut self, k: [u8; 32], v: u64) -> u64 { let n = self.balances[&k] - v; self.balances.insert(disclose(k), disclose(n)); n }
  pub fn read_balance(&self, k: &[u8; 32]) -> u64 { self.balances.get(k).copied().unwrap_or(0) }
}
