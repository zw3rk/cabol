type scalar =
  | String of string
  | Integer of Z.t
  | Boolean of bool
  | Address of Cabol_kernel.Credential.address
  | Value of Cabol_kernel.Value.t
  | Lovelace of Cabol_kernel.Types.Lovelace.t
  | Posix_time of Cabol_kernel.Types.Posix_time.t
  | Payment_key_hash of Cabol_kernel.Types.Pub_key_hash.t

let string_of_scalar = function
  | String value -> Printf.sprintf "%S" value
  | Integer value -> Z.to_string value
  | Boolean value -> string_of_bool value
  | Address address ->
      let string_of_payment
          (credential : Cabol_kernel.Credential.payment_credential) =
        match credential with
        | Cabol_kernel.Credential.PubKey hash ->
            Printf.sprintf "PubKey(%S)"
              (Cabol_kernel.Types.Pub_key_hash.to_string hash)
        | Cabol_kernel.Credential.Script hash ->
            Printf.sprintf "Script(%S)"
              (Cabol_kernel.Types.Script_hash.to_string hash)
      in
      let string_of_stake = function
        | None -> "None"
        | Some (Cabol_kernel.Credential.PubKey hash) ->
            Printf.sprintf "Some(PubKey(%S))"
              (Cabol_kernel.Types.Pub_key_hash.to_string hash)
        | Some (Cabol_kernel.Credential.Script hash) ->
            Printf.sprintf "Some(Script(%S))"
              (Cabol_kernel.Types.Script_hash.to_string hash)
      in
      Printf.sprintf "Address(payment=%s; stake=%s; network=%s)"
        (string_of_payment address.payment)
        (string_of_stake address.stake)
        (Option.fold ~none:"None" ~some:(fun network ->
             Printf.sprintf "Some(%d)" network) address.network)
  | Value value -> Cabol_kernel.Value.to_string value
  | Lovelace value ->
      Printf.sprintf "Lovelace(%s)"
        (Cabol_kernel.Types.Lovelace.to_string value)
  | Posix_time value ->
      Printf.sprintf "PosixTime(%s)"
        (Cabol_kernel.Types.Posix_time.to_string value)
  | Payment_key_hash hash ->
      Printf.sprintf "%S"
        (Cabol_kernel.Types.Pub_key_hash.to_string hash)

let scalar_matches element = function
  | String _ -> element = Typed.String
  | Integer _ -> element = Typed.Integer
  | Boolean _ -> element = Typed.Boolean
  | Address _ -> element = Typed.Address
  | Value _ -> element = Typed.Value
  | Lovelace _ -> element = Typed.Lovelace
  | Posix_time _ -> element = Typed.Posix_time
  | Payment_key_hash _ -> element = Typed.Payment_key_hash

let scalar_equal left right =
  match left, right with
  | String left, String right -> String.equal left right
  | Integer left, Integer right -> Z.equal left right
  | Boolean left, Boolean right -> Bool.equal left right
  | Address left, Address right ->
      string_of_scalar (Address left) = string_of_scalar (Address right)
  | Value left, Value right -> Cabol_kernel.Value.equal left right
  | Lovelace left, Lovelace right ->
      Cabol_kernel.Types.Lovelace.equal left right
  | Posix_time left, Posix_time right ->
      Cabol_kernel.Types.Posix_time.equal left right
  | Payment_key_hash left, Payment_key_hash right ->
      Cabol_kernel.Types.Pub_key_hash.to_string left
      = Cabol_kernel.Types.Pub_key_hash.to_string right
  | _ -> false

let scalar_signer_membership needle payload =
  List.exists
    (fun candidate ->
      match needle, candidate with
      | String needle, Payment_key_hash hash ->
          String.equal needle
            (Cabol_kernel.Types.Pub_key_hash.to_string hash)
      | Payment_key_hash needle, Payment_key_hash hash ->
          Cabol_kernel.Types.Pub_key_hash.equal needle hash
      | _ -> false)
    payload
