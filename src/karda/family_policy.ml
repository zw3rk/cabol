(** Public Family_policy facade (FL-W2 topology).

    Semantics live once in {!Family_policy_impl} (private). This module seals
    the historical public API: [legs] / [action_branch] / [recognise] only.
    Selected-leg spans stay private; Surface reads them from the impl. *)

include Family_policy_impl

(* Re-project through the sealed [legs] type (nominal vs private impl). *)
let recognise (program : Syntax.program) : legs option =
  match Family_policy_impl.recognise_located program with
  | None -> None
  | Some r ->
      let branch (b : Family_policy_impl.action_branch) : action_branch =
        {
          tag = b.Family_policy_impl.tag;
          tag_span = b.Family_policy_impl.tag_span;
          authorized = b.Family_policy_impl.authorized;
          threshold = b.Family_policy_impl.threshold;
          deadline = b.Family_policy_impl.deadline;
          paid = b.Family_policy_impl.paid;
        }
      in
      let impl = r.Family_policy_impl.legs in
      Some
        {
          authorized = impl.Family_policy_impl.authorized;
          threshold = impl.Family_policy_impl.threshold;
          deadline = impl.Family_policy_impl.deadline;
          signer_datum_field = impl.Family_policy_impl.signer_datum_field;
          validity_datum_field = impl.Family_policy_impl.validity_datum_field;
          datum_fields = impl.Family_policy_impl.datum_fields;
          message = impl.Family_policy_impl.message;
          sha256 = impl.Family_policy_impl.sha256;
          authority = impl.Family_policy_impl.authority;
          mints_one = impl.Family_policy_impl.mints_one;
          paid = impl.Family_policy_impl.paid;
          always = impl.Family_policy_impl.always;
          dispatch =
            Option.map
              (fun (claim, cancel) -> (branch claim, branch cancel))
              impl.Family_policy_impl.dispatch;
        }
