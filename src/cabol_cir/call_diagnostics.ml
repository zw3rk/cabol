(** See [call_diagnostics.mli]. Messages and arities are the legacy
    CPS transform's located refusals (9865d8420 src/cps/transform.ml):
    [raise_located] handlers for the V-C / I-C / XR / R4* probes. *)

module Ast = Cabol_common.Ast

exception Refusal of Ast.loc * string

let raise_located loc msg = raise (Refusal (loc, msg))

let upper s = String.uppercase_ascii s

let lower s = String.lowercase_ascii s

(* (upper-case name, expected USING count, bare message on mismatch) *)
let specs : (string * int * string) list =
  let no_using n =
    (upper n, 0, n ^ " takes no USING params and requires a RETURNING variable")
  in
  let req n arity params =
    (upper n, arity, n ^ " requires (" ^ params ^ ") and a RETURNING variable")
  in
  [ no_using "tx-valid-from";
    no_using "tx-valid-to";
    no_using "count-tx-reference-inputs";
    req "count-tx-reference-inputs-at-script" 1 "script-hash";
    no_using "count-tx-inputs-at-own-address";
    no_using "own-script-credential";
    no_using "own-script-hash";
    req "script-credential-equals" 2 "declared-credential, context-credential";
    no_using "count-tx-outputs-at-own-script";
    req "value-paid-to-own-script" 2 "policy, name";
    no_using "reward-credential";
    no_using "count-tx-withdrawals";
    req "count-tx-withdrawals-at-credential" 1 "credential";
    no_using "sum-withdrawal-lovelace";
    req "withdrawal-lovelace-at-credential" 1 "credential";
    no_using "count-tx-votes";
    no_using "count-tx-inputs";
    no_using "count-tx-outputs";
    no_using "sum-input-lovelace";
    no_using "sum-output-lovelace";
    req "sum-output-value-of-asset" 2 "policy, name";
    req "sum-reference-input-value-of-asset" 2 "policy, name";
    req "count-tx-outputs-at-script-with-asset" 3 "script-hash, policy, name";
    req "count-tx-inputs-at-script-with-asset" 3 "script-hash, policy, name";
    req "count-output-assets" 1 "N : Integer";
    req "count-input-assets" 1 "N : Integer";
    no_using "count-mint-assets";
    req "count-mint-assets-under-policy" 1 "policy";
    req "value-of-nth-input-asset" 3 "index, policy, name";
    req "value-of-nth-output-asset" 3 "index, policy, name";
    req "value-of-nth-reference-input-asset" 3 "index, policy, name";
    req "map-value-of-key" 2 "map, key";
    req "map-contains-key" 2 "map, key";
    req "map-entry-count" 1 "map";
    req "data-as-integer" 1 "data";
    req "data-as-bytestring" 1 "data" ]

let check_validate_time loc name using_params returning =
  let lname = lower name in
  match using_params, returning with
  | [ _ ], None -> ()
  | _ ->
      raise_located loc
        (lname
         ^ " takes exactly one USING bound (POSIX ms) and no RETURNING variable")

let check_call ~loc ~name ~using_params ~returning =
  let up = upper name in
  if up = "VALIDATE-TIME-AT-OR-BEFORE" || up = "VALIDATE-TIME-AT-OR-AFTER" then
    check_validate_time loc name using_params returning
  else
    match List.find_opt (fun (n, _, _) -> n = up) specs with
    | None -> ()
    | Some (_, arity, msg) -> (
        match using_params, returning with
        | params, Some _ when List.length params = arity -> (
            (* Bounded censuses take a compile-time literal index. *)
            match up, params with
            | ("COUNT-OUTPUT-ASSETS" | "COUNT-INPUT-ASSETS"), [ op ] -> (
                match op with
                | Ast.OpInteger _ -> ()
                | _ ->
                    raise_located loc
                      (lower name ^ " N must be an integer literal"))
            | _ -> ())
        | _ -> raise_located loc msg)
