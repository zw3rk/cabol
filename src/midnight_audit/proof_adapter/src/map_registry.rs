//! Code-owned enrollment for the exact C1 Bytes32/Uint64 map boundary.
//!
//! Provenance: `lode/MIDNIGHT_NEXT.md` N2; the SDK private-file envelope and
//! code-owned artifact registry are agreed, but actual C1 artifacts are not
//! enrolled yet. This registry therefore ships EMPTY and every lookup fails
//! closed with `map-enrollment-missing`. Requests cannot self-enroll arbitrary
//! circuits: digests live here in code, never in the request. Do not invent
//! artifact hashes; the controller enrolls real C1 digests when they exist.

use crate::AppError;

/// One enrolled map boundary: the exact nominal triple plus the certified
/// artifact digests that tie it to the circuit that actually constrains it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct MapEnrollment {
    pub profile: &'static str,
    pub contract: &'static str,
    pub circuit: &'static str,
    pub bzkir_sha256: &'static str,
    pub prover_key_sha256: &'static str,
    pub verifier_key_sha256: &'static str,
    pub zkir_text_sha256: &'static str,
}

/// Enrolled map boundaries. Intentionally empty: no C1 artifacts are enrolled
/// yet, so every map prove path fails closed until the controller enrolls the
/// real C1 Bytes32/Uint64 digests here.
pub fn enrolled_map_boundaries() -> &'static [MapEnrollment] {
    &[]
}

/// Look up the code-owned enrollment for a validated request triple. Missing
/// enrollments refuse; the request's own strings never enroll anything.
pub fn lookup_enrollment(
    profile: &str,
    contract: &str,
    circuit: &str,
) -> Result<&'static MapEnrollment, AppError> {
    enrolled_map_boundaries()
        .iter()
        .find(|row| {
            row.profile == profile && row.contract == contract && row.circuit == circuit
        })
        .ok_or(AppError {
            code: "map-enrollment-missing",
            message: "no code-owned enrollment covers this map contract and circuit",
        })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::map_request::MAP_PROFILE_C1;

    #[test]
    fn registry_ships_empty_and_fails_closed() {
        assert!(
            enrolled_map_boundaries().is_empty(),
            "no C1 artifacts are enrolled yet; fail closed"
        );
    }

    #[test]
    fn known_shape_lookup_still_refuses_without_enrollment() {
        let error =
            lookup_enrollment(MAP_PROFILE_C1, "LEDGER-MAP-LOOKUP", "lookup")
                .expect_err("unenrolled triple must refuse");
        assert_eq!(error.code, "map-enrollment-missing");
    }

    #[test]
    fn arbitrary_circuits_cannot_self_enroll() {
        for (contract, circuit) in [
            ("PURE-HASH-COMMITMENT", "commit"),
            ("ANYTHING", "anything"),
            ("", ""),
        ] {
            let error = lookup_enrollment(MAP_PROFILE_C1, contract, circuit)
                .expect_err("nothing is enrolled");
            assert_eq!(error.code, "map-enrollment-missing");
        }
    }
}
