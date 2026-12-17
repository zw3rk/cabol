// MinoCrab (Rust -> Midnight) reference implementation.
// STATUS: reference_only_toolchain_unavailable -- no minocrab binary was found on
// this host (PATH, /nix/store, /Users/angerman/Projects checked 2026-12-17; see
// ../../manifest.json). This file is NOT compiled or measured by the runner;
// it records the intended MinoCrab semantics for the shared workload.
pub struct BulletinBoard { pub board_status: u64, pub current_message: [u8; 64], pub author_public_key: [u8; 32] }
// witness: get_local_witness() -> [u8; 32] (private, never disclosed)
// derived = persistent_hash(pad(10, "bboard:pk:"), secret)
impl BulletinBoard {
  pub fn post_message(&mut self, passing_message: [u8; 64], secret: [u8; 32]) -> Result<(), &str> {
    if self.board_status != 0 { return Err("BB-POST-001: BOARD IS OCCUPIED"); }
    let derived = persistent_hash(pad10(b"bboard:pk:"), secret);
    self.board_status = disclose(1); self.current_message = disclose(passing_message);
    self.author_public_key = disclose(derived); Ok(())
  }
  pub fn clear_message(&mut self, secret: [u8; 32]) -> Result<(), &str> {
    if self.board_status != 1 { return Err("BB-CLEAR-001: BOARD IS VACANT"); }
    let derived = persistent_hash(pad10(b"bboard:pk:"), secret);
    if derived != self.author_public_key { return Err("BB-AUTH-001: NOT THE AUTHOR"); }
    self.board_status = disclose(0); self.current_message = disclose([0u8; 64]);
    self.author_public_key = disclose([0u8; 32]); Ok(())
  }
}
