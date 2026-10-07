(* RESIDUAL-CLOSURE R1 lane K1 — the 17 KARD-E2832 no-export postures.

   Lane K1's terminal record (2026-10-07, branch family/k1-res01): every
   row's artifact is a CORRECT refusal. The locked four-part module form
   (KRD-03) requires imports, a policy lambda, exactly one purpose
   combinator, and an explicit exportValidator registration; these 17
   artifacts declare no purpose combinator ON PURPOSE —

     - library-only modules (the source declares no on-chain endpoint):
       CU-083, CU-085, CU-087, CU-088, CU-089, CU-084 (pattern library
       whose coordination endpoint is the minting callback body that is
       not in the file), CU-228, CU-229;
     - non-spending/rewarding or multi-purpose sources: CU-052 (whole-
       body minting), CU-060 (certifying publish + rewarding withdraw),
       CU-115 (one tri-purpose mint/spend/reward script), CU-160 (one
       datum-blind spending base + two rewarding withdraw-zero stake
       validators), CU-161 (two rewarding endpoints whose legs read the
       withdrawals), CU-162 (proposing), CU-166 (certifying),
       CU-167 (voting), CU-226 (tri-purpose mint/spend/withdraw).

   The register fixes this posture: KRD-17's no-export rung records the
   gap in LIMITATIONS and "does not check green" (KRD-22's DON'T); a
   checker that accepted any of these would ship surface without
   semantics (KRD-17). This test pins exactly that: each artifact, read
   from the corpus tree (dune deps — the test reruns when an artifact
   changes), refuses KARD-E2832 with the module-form message naming the
   missing part ("applies none"). If a later lane flips one of these
   rows — by rewriting the artifact to the four-part form (legitimate
   only when the row's subject becomes one statable endpoint) or by
   changing the checker — this test fails and the disposition must be
   re-recorded, not silently drifted. *)

open OUnit2
open Cabol_karda

(** (env var set by the dune stanza, corpus unit id) — row order follows
    the work order's table. *)
let units =
  [ ("K1_RES_01", "CU-052-cip-113-programmable-tokens-core");
    ("K1_RES_02", "CU-060-pyth-crosschain-cardano-components");
    ("K1_RES_03", "CU-083-withdraw-zero-stake-validator");
    ("K1_RES_04", "CU-084-transaction-level-minting");
    ("K1_RES_05", "CU-085-merkleized-validator");
    ("K1_RES_06", "CU-087-utxo-indexer");
    ("K1_RES_07", "CU-088-linked-list");
    ("K1_RES_08", "CU-089-validity-range-handling");
    ("K1_RES_09", "CU-115-teddyswap-uada");
    ("K1_RES_10", "CU-160-wsc-programmable-token-proof-of-concept");
    ("K1_RES_11", "CU-161-plinth-plutarch-comparison-smart-tokens-");
    ("K1_RES_12", "CU-162-plinth-plutarch-comparison-guardrail-pro");
    ("K1_RES_13", "CU-166-plinth-plutarch-comparison-certifying-vo");
    ("K1_RES_14", "CU-167-plinth-plutarch-comparison-voting-hot-co");
    ("K1_RES_15", "CU-226-bifrost-bridge");
    ("K1_RES_16", "CU-228-scalus-merkle-tree");
    ("K1_RES_17", "CU-229-scalus-merkle-patricia-forestry") ]

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

let artifact_path env =
  match Sys.getenv_opt env with
  | Some path -> path
  | None ->
      assert_failure
        (env ^ ": artifact dep missing — the dune stanza must setenv it")

(** The route the [karda check] CLI drives, as the locked-route lane's
    harness wraps it: refusals surface as [Invalid_argument] carrying the
    structured code + span legacy rendering. *)
let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let test_no_export_posture (env, unit) _ctxt =
  let path = artifact_path env in
  let src = read_file path in
  match compile_auto ~path src with
  | Ok _ ->
      assert_failure
        (unit
       ^ ": expected the KARD-E2832 no-export refusal; the artifact \
          compiled — the recorded posture flipped, re-record the \
          disposition (KRD-17: no-export does not check green)")
  | Error message ->
      assert_bool
        (unit ^ ": expected code KARD-E2832 in: " ^ message)
        (contains_sub ~sub:"KARD-E2832" message);
      assert_bool
        (unit
         ^ ": expected the module-form wording naming the missing part \
            (\"applies none\") in: " ^ message)
        (contains_sub ~sub:"applies none" message)

let suite =
  "K1-no-export-postures"
  >::: List.map (fun row -> snd row >:: test_no_export_posture row) units

let () = run_test_tt_main suite
