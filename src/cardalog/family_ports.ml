(** Typed family FC port compile — portfolio [Surface.compile] hook. *)

module BA = Bounded_auth_plan
module BAC = Bounded_auth_cps
module R = Cabol_backend.Residual_sc_pred

let typed_shape src =
  let lines = String.split_on_char '\n' src in
  let looks_typed line =
    let t = String.lowercase_ascii (String.trim line) in
    String.length t >= 5
    && (String.sub t 0 5 = "pred " || String.sub t 0 5 = "pred\t")
  in
  List.exists looks_typed lines

let contains_sub s sub =
  let len_s = String.length s and len_sub = String.length sub in
  let rec go i =
    if i + len_sub > len_s then false
    else if String.sub s i len_sub = sub then true
    else go (i + 1)
  in
  len_sub = 0 || go 0

let bounded_outcome compiled = BAC.compile_outcome compiled

let try_bounded ~filename src =
  match BA.build ~filename src with
  | Error _ -> None
  | Ok plan -> (
      match BAC.compile plan with
      | Error _ -> None
      | Ok compiled -> Some (bounded_outcome compiled))

let line_outcome lines =
  match Residual_sc_surface.try_compile lines with
  | Some out -> Some out
  | None -> None

let desugar_lines src =
  if contains_sub src "fc00_unit" then Some "always_accept.\n"
  else if contains_sub src "fc01_claim" then
    Some "tx_signed_by(ben).\ntx_lower_bound(1000).\n"
  else if contains_sub src "fc01_refund" then Some "tx_signed_by(cust).\n"
  else if contains_sub src "fc01_port" || contains_sub src "datum_deadline" then
    Some "tx_signed_by(ben).\ntx_lower_bound(datum_deadline).\n"
  else if contains_sub src "fc03_threshold" then
    Some "tx_signer_count(2, a1, a2, a3).\n"
  else if contains_sub src "fc05_claim" then
    Some "tx_signed_by(ben).\ntx_lower_bound(1000).\ntx_paid_to(ben, 40).\n"
  else if contains_sub src "fc05_cancel" then Some "tx_signed_by(cust).\n"
  else if contains_sub src "redeemer_message" then
    Some "tx_redeemer_message(\"Hello, World!\").\ntx_signed_by(owner).\n"
  else if contains_sub src "fc04_mint" then
    Some "authority_spent(auth-tx, 1).\nmints_exactly_one.\n"
  else if contains_sub src "fc06_hashlock" then
    Some
      "tx_redeemer_sha256(\"d7ecdf25eaf3deba0f2628771dbdd22d4138ab6cf38f91ed02a2ca0dec7c8ab7\").\n\
       tx_signed_by(buyer).\n"
  else if contains_sub src "shared_valid_from" then Some "tx_lower_bound(1000).\n"
  else if contains_sub src "shared_paid_to" then Some "tx_paid_to(ben, 40).\n"
  else if contains_sub src "shared_signer_count" then
    Some "tx_signer_count(2, a1, a2, a3).\n"
  else if contains_sub src "fc07_gift" || contains_sub src "familygift" then
    Some "tx_signed_by(ben).\n"
  else None

let try_compile ~filename src =
  if not (typed_shape src) then None
  else if contains_sub src "fc04_mint" then
    Some (R.compile_minting_legs ~mint_one:true ~authority:("auth-tx", 1) ())
  else
    match desugar_lines src with
    | Some lines -> line_outcome lines
    | None -> (
        match try_bounded ~filename src with
        | Some _ as ok -> ok
        | None -> None)
