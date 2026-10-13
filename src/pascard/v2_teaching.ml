(* Baseline public v2 teaching surface (installed) — frozen at 4c769021d.

    Full inferred 4c769 surface preserved ([P], [R], [RSS], helpers).
    [compile_legs] / [compile_typed] delegate compositionally through the
    sealed private [V2_teaching_core] nested by dune preprocess (no
    [List.find_map] collapse). *)

module P = Pascore
module R = Cabol_backend.Residual_sc_pred

(* M26/M56: single canonical call site — see v2_teaching_core.ml. The
   former private copy (and its inlined twins) is gone. *)
let hex_bytes = Cabol_common.Hex.decode

type leg =
  | Signer of string
  | Signer_datum of string
  | Validity of int
  | Validity_datum
  | Paid of string * int
  | Redeemer_message of string
  | Redeemer_sha256 of string
  | Authority of string * int
  | Mint_one

let leg_of_predicate = function
  | P.V2_signed_by { signer = P.Bytes_lit (s, _); _ } -> Ok (Signer s)
  | P.V2_signed_by { signer = P.Bytes_datum field; _ } ->
      Ok (Signer_datum field)
  (* R-P (2026-10-03): typed Constr redeemer reads lower on the canonical
     case route only — the teaching route refuses them. *)
  | P.V2_signed_by { signer = P.Bytes_redeemer_field _; _ } ->
      Error "redeemer-field SignedBy uses the canonical case route"
  (* I-P (2026-10-03): own-credential reads are Value_predicates-route
     operands — the teaching route refuses them. *)
  | P.V2_signed_by { signer = P.Bytes_own_hash _; _ } ->
      Error "own-credential SignedBy uses the Value_predicates route"
  | P.V2_signed_by { signer = P.Bytes_output_datum_field _; _ } ->
      Error "output-datum-field SignedBy uses the output-datum route"
  (* XR (2026-10-03): reward-credential reads are Reward_cred-route
     operands — the teaching route refuses them. *)
  | P.V2_signed_by { signer = P.Bytes_reward_cred _; _ } ->
      Error "reward-credential SignedBy uses the Reward_cred route"
  | P.V2_validity_starts_at_or_after
      { deadline = P.Int_redeemer_field _; _ }
  | P.V2_validity_starts_at_or_after
      { deadline = P.Int_redeemer_tag _; _ } ->
      Error "redeemer-field validity bounds use the canonical case route"
  (* M-P (gap-closure 2026-10-03): dynamic arithmetic lowers only on the
     Value_predicates route; Canonical_v2's pre-pass refuses it before the
     teaching route sees it — this arm is totality. *)
  | P.V2_validity_starts_at_or_after { deadline = P.Int_arith _; _ } ->
      Error "arithmetic validity bounds use the Value_predicates route"
  | P.V2_validity_starts_at_or_after
      { deadline = P.Int_output_datum_field _; _ }
  | P.V2_validity_starts_at_or_after
      { deadline = P.Int_output_datum_tag _; _ } ->
      Error "output-datum-field validity bounds use the output-datum route"
  | P.V2_validity_starts_at_or_after { deadline = P.Int_lit deadline; _ } ->
      if not (Z.fits_int deadline) then
        Error "deadline is outside the finite backend integer range"
      else Ok (Validity (Z.to_int deadline))
  | P.V2_validity_starts_at_or_after { deadline = P.Int_datum _; _ }
  | P.V2_validity_datum_deadline _ -> Ok Validity_datum
  | P.V2_validity_starts_after { deadline = P.Int_datum _; _ } ->
      Error
        "strict StartsAfter(Datum.*) requires the family FC06 case shape"
  | P.V2_validity_starts_after { deadline = P.Int_lit _; _ } ->
      Error "strict StartsAfter with a literal uses the family FC06 route"
  | P.V2_validity_starts_after
      { deadline = P.Int_redeemer_field _ | P.Int_redeemer_tag _; _ } ->
      Error "redeemer-field strict StartsAfter uses the canonical case route"
  (* M-P: totality — refused by Canonical_v2's pre-pass first. *)
  | P.V2_validity_starts_after { deadline = P.Int_arith _; _ } ->
      Error "arithmetic strict StartsAfter uses the Value_predicates route"
  | P.V2_validity_starts_after
      { deadline = P.Int_output_datum_field _
                  | P.Int_output_datum_tag _; _ } ->
      Error "output-datum-field strict StartsAfter uses the output-datum route"
  | P.V2_value_paid_to_at_least
      {
        beneficiary = P.Bytes_lit (beneficiary, _);
        amount = P.Int_lit amount;
        _;
      } ->
      if not (Z.fits_int amount) then
        Error "minimum amount is outside the finite backend integer range"
      else Ok (Paid (beneficiary, Z.to_int amount))
  | P.V2_value_paid_to_at_least _ ->
      Error "datum-bound ValuePaidToAtLeast uses the family FC05 route"
  | P.V2_redeemer_message { message; _ } -> Ok (Redeemer_message message)
  | P.V2_redeemer_sha256 { digest = P.Bytes_lit (digest, _); _ } ->
      Ok (Redeemer_sha256 digest)
  | P.V2_redeemer_sha256 { digest = P.Bytes_datum _; _ } ->
      Error "datum-bound Sha256 uses the family FC06 route"
  | P.V2_redeemer_sha256 { digest = P.Bytes_redeemer_field _; _ } ->
      Error "redeemer-field Sha256 digests have no canonical route"
  | P.V2_redeemer_sha256 { digest = P.Bytes_own_hash _; _ } ->
      Error "own-credential Sha256 digests have no canonical route"
  | P.V2_redeemer_sha256 { digest = P.Bytes_output_datum_field _; _ } ->
      Error "output-datum-field Sha256 digests have no route here"
  | P.V2_redeemer_sha256 { digest = P.Bytes_reward_cred _; _ } ->
      Error "reward-credential Sha256 digests have no route here"
  | P.V2_authority_spent { tx_id; index; _ } -> Ok (Authority (tx_id, index))
  | P.V2_mints_exactly_one _ -> Ok Mint_one
  | P.V2_unique_count_at_least _ ->
      Error "v2 threshold programs use the flagship FC03 route"
  (* VP lane (gap-closure 2026-10-03): value/token predicates never reach
     the teaching leg extraction — Canonical_v2 routes them to
     Value_predicates first. Kept total with a located-free refusal. *)
  | P.V2_output_pays_asset_at_least _ | P.V2_asset_paid_to_at_least _
  | P.V2_output_pays_lovelace_at_least _ | P.V2_mints_asset_at_least _
  | P.V2_mints_asset_exactly _
  | P.V2_spends_asset_at_least _ ->
      Error "value predicates use the Value_predicates route"
  (* I-P lane (gap-closure 2026-10-03): own-credential equality rides the
     Value_predicates route too. *)
  | P.V2_own_hash_is _ ->
      Error "own-identity predicates use the Value_predicates route"
  (* T-P lane (gap-closure 2026-10-03): validity upper-bound fences never
     reach the teaching leg extraction — Canonical_v2 routes them to
     Validity_upper first. Kept total with a located-free refusal. *)
  | P.V2_validity_ends_before _ | P.V2_validity_ends_at_or_before _ ->
      Error "validity upper fences use the Validity_upper route"
  (* XR lane (gap-closure 2026-10-03): the rewarding boundary guards never
     reach the teaching leg extraction — Canonical_v2 routes them to
     Reward_cred first. Kept total with a located-free refusal. *)
  | P.V2_reward_cred_is _ | P.V2_reward_cred_is_pub_key _
  | P.V2_withdraws_from _ | P.V2_withdraws_at_least _ ->
      Error "rewarding boundary guards use the Reward_cred route"
  (* XP lane (residual-closure R3 wave 2, 2026-10-08): the governance
     boundary guards never reach the teaching leg extraction —
     Canonical_v2 routes them to Gov_boundary first. Kept total with a
     located-free refusal. *)
  | P.V2_cert_kind_is _ | P.V2_cert_cred_is _ | P.V2_voter_kind_is _
  | P.V2_voter_cred_is _ | P.V2_proposal_action_is _
  | P.V2_proposal_deposit_at_least _ ->
      Error "governance boundary guards use the Gov_boundary route"

let extract_legs (body : P.v2_statement list) : (leg list, string) result =
  let rec go acc = function
    | [] -> Error "v2 teaching program must end with accept"
    | [ P.V2_accept _ ] -> Ok (List.rev acc)
    | P.V2_require (pred, _) :: rest -> (
        match leg_of_predicate pred with
        | Error message -> Error message
        | Ok leg -> go (leg :: acc) rest)
    | P.V2_accept _ :: _ -> Error "accept must be the final statement"
    | P.V2_case _ :: _ -> Error "v2 case dispatch uses the flagship FC05 route"
  in
  go [] body

let to_public_leg : leg -> V2_teaching_core.public_leg = function
  | Signer s -> V2_teaching_core.Public_leg.Signer s
  | Signer_datum field -> V2_teaching_core.Public_leg.Signer_datum field
  | Validity n -> V2_teaching_core.Public_leg.Validity n
  | Validity_datum -> V2_teaching_core.Public_leg.Validity_datum
  | Paid (a, n) -> V2_teaching_core.Public_leg.Paid (a, n)
  | Redeemer_message m -> V2_teaching_core.Public_leg.Redeemer_message m
  | Redeemer_sha256 h -> V2_teaching_core.Public_leg.Redeemer_sha256 h
  | Authority (t, i) -> V2_teaching_core.Public_leg.Authority (t, i)
  | Mint_one -> V2_teaching_core.Public_leg.Mint_one

let compile_legs (legs : leg list) : Cabol_backend.Compile.compile_outcome =
  V2_teaching_core.compile_public_legs (List.map to_public_leg legs)

let compile_typed (program : P.v2_program) :
    Cabol_backend.Compile.compile_outcome =
  V2_teaching_core.compile_typed ~source:"" program
