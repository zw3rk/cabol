(** Release-profile gate: implementation. See {!Debug_env} for the contract. *)

let is_release = Release_profile.is_release

let is_gated name =
  let prefix = "CABOL_DEBUG_" in
  let n = String.length name and p = String.length prefix in
  (n >= p && String.sub name 0 p = prefix)
  ||
  match name with
  | "CABOL_TOTALITY_TRACE" | "CABOL_TOTALITY_TRACE_TERMS"
  | "CABOL_BETA2_KEEPER_LOG"
  | "CABOL_CARDALOG_PUBLIC_PROFILE_TESTING"
  | "CABOL_CARDALOG_TEST_FAIL_MANIFEST"
  | "CABOL_CARDALOG_TEST_FAIL_RENAME_AT"
  | "CABOL_CARDALOG_TEST_FAIL_VALIDATION"
  | "CABOL_PHASE_TIMINGS"
  | "LANE90_DUMP_ELIDABLE" -> true
  | _ -> false

let get_opt name =
  if is_release && is_gated name then None else Sys.getenv_opt name

let is_set name = get_opt name <> None

let is_enabled name = get_opt name = Some "1"

(** Release-profile flag under txid-width's name. *)
let release_build = is_release

(** txid-width's reader: blanket release-ignore for every name (NOT the
    fine-grained gate above). Preserves all 58 txid call sites verbatim,
    including non-debug names (PATH, *_CLI, *_ROOT) read in dev builds. *)
let getenv_opt name = if is_release then None else Sys.getenv_opt name
