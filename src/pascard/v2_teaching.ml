(** General v2 Pascal teaching compile — family FC ports and shared examples.

    Flagship FC01/FC03/FC05 dispatch stays in {!Canonical_v2}; everything
    else that parses as v2 Menhir Pascal lowers here through the shared
    {!Cabol_backend.Residual_sc_pred} builders. *)

module P = Pascore
module R = Cabol_backend.Residual_sc_pred
module RSS = Residual_sc_surface

let hex_bytes hex =
  let n = String.length hex in
  if n mod 2 <> 0 then None
  else
    try
      Some
        (Bytes.init (n / 2) (fun i ->
             Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2))))
    with _ -> None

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
  | P.V2_value_paid_to_at_least
      { beneficiary = P.Bytes_lit (beneficiary, _); amount = P.Int_lit amount; _ } ->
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
  | P.V2_authority_spent { tx_id; index; _ } -> Ok (Authority (tx_id, index))
  | P.V2_mints_exactly_one _ -> Ok Mint_one
  | P.V2_unique_count_at_least _ ->
      Error "v2 threshold programs use the flagship FC03 route"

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

let compile_legs (legs : leg list) : Cabol_backend.Compile.compile_outcome =
  if legs = [] then R.compile_accept_all ()
  else
    let signers = List.filter_map (function Signer s -> Some s | _ -> None) legs in
    let signer_datum =
      List.find_map (function Signer_datum _ -> Some () | _ -> None) legs
    in
    let deadline =
      List.find_map (function Validity n -> Some n | _ -> None) legs
    in
    let paid =
      List.find_map (function Paid (a, n) -> Some (a, n) | _ -> None) legs
    in
    let message =
      List.find_map (function Redeemer_message m -> Some m | _ -> None) legs
    in
    let sha256 =
      List.find_map
        (function Redeemer_sha256 h -> hex_bytes h | _ -> None)
        legs
    in
    let authority =
      List.find_map (function Authority (t, i) -> Some (t, i) | _ -> None) legs
    in
    let mint_one = List.exists (function Mint_one -> true | _ -> false) legs in
    let datum_validity =
      List.exists (function Validity_datum -> true | _ -> false) legs in
    if datum_validity && signer_datum <> None then
      Datum_bound.compile ~beneficiary:(Some ("beneficiary", 0))
        ~deadline:(Some ("deadline", 1)) ()
    else if datum_validity then (
      if paid <> None then
        Cabol_backend.Compile.
          {
            artifacts = None;
            diagnostics =
              [ Cabol_backend.Diagnostic.error ~code:"PASC-P5-E012"
                  ~message:
                    "Datum.deadline validity composes with signer checks only"
                  ~origin:Cabol_backend.Diagnostic.Lowering
                  ~language_id:"pascard" () ];
          }
      else RSS.compile_datum_deadline_signers ~signers ())
    else if authority <> None || mint_one then
      R.compile_minting_legs ?authority ~mint_one ()
    else if message <> None || sha256 <> None then
      R.compile_redeemer_legs ?message ?digest:sha256 ~signers ()
    else R.compile_residual_sc_legs ~signers ?deadline ?paid ()

let compile_typed (program : P.v2_program) : Cabol_backend.Compile.compile_outcome =
  match extract_legs program.P.body with
  | Error message ->
      Cabol_backend.Compile.
        {
          artifacts = None;
          diagnostics =
            [ Cabol_backend.Diagnostic.error ~code:"PASC-P5-E012" ~message
                ~origin:Cabol_backend.Diagnostic.Lowering ~language_id:"pascard" ()
            ];
        }
  | Ok legs -> compile_legs legs
