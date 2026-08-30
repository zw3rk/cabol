(** Parse census-owned frozen Plutus [Data] trees for FE semantic execution.

    The Python semantic authority exports cases as JSON using the tagged
    encoding [b/i/c/l/m]. This module rebuilds [Uplc_ast.data] values for
    [Eval_reference.evaluate_validator_with_data]. Expected outcomes stay in
    the census; only inputs cross the boundary. *)

open Cabol_uplc.Uplc_ast

let fail msg = invalid_arg ("family_frozen_data: " ^ msg)

let hex_digit c =
  match c with
  | '0' .. '9' -> Char.code c - Char.code '0'
  | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
  | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
  | _ -> fail "invalid hex digit"

let hex_to_bytes hex =
  if String.length hex mod 2 <> 0 then fail "odd-length hex";
  Bytes.init (String.length hex / 2) (fun i ->
      Char.chr (hex_digit hex.[i * 2] lsl 4 + hex_digit hex.[i * 2 + 1]))

let rec parse_json = function
  | `List [ `String "b"; `String hex ] -> B (hex_to_bytes hex)
  | `List [ `String "i"; `Int n ] -> I (Z.of_int n)
  | `List [ `String "c"; `Int tag; `List fields ] ->
      Constr (Z.of_int tag, List.map parse_json fields)
  | `List [ `String "l"; `List items ] -> DataList (List.map parse_json items)
  | `List [ `String "m"; `List pairs ] ->
      Map
        (List.map
           (function
             | `List [ key; value ] -> (parse_json key, parse_json value)
             | _ -> fail "malformed map pair")
           pairs)
  | _ -> fail "malformed data node"

type frozen_case = {
  id : string;
  policy : string;
  variant : string;
  expected : string;
  input : data;
  input_sha256 : string;
}

type semantic_case = frozen_case
type abi_case = frozen_case

type frozen_cases = {
  schema : string;
  semantic_root : string;
  semantic_cases : frozen_case list;
  abi_cases : frozen_case list;
}

let required_schema = "cabol.family.frozen-cases/1"
let expected_semantic_count = 77
let expected_abi_count = 54

let unique_ids cases label =
  let seen = ref [] in
  List.iter
    (fun (case : frozen_case) ->
      if List.mem case.id !seen then
        fail (label ^ " duplicate id " ^ case.id);
      seen := case.id :: !seen)
    cases

let validate loaded =
  if loaded.schema <> required_schema then fail "schema";
  if List.length loaded.semantic_cases <> expected_semantic_count then
    fail "semantic_cases count";
  if List.length loaded.abi_cases <> expected_abi_count then fail "abi_cases count";
  unique_ids loaded.semantic_cases "semantic_cases";
  unique_ids loaded.abi_cases "abi_cases";
  loaded

let parse_semantic_case : Yojson.Safe.t -> semantic_case = function
  | `Assoc fields -> (
      let find key =
        match List.assoc_opt key fields with
        | Some value -> value
        | None -> fail ("missing field " ^ key)
      in
      {
        id = (match find "id" with `String s -> s | _ -> fail "id");
        policy = (match find "policy" with `String s -> s | _ -> fail "policy");
        variant = (match find "variant" with `String s -> s | _ -> fail "variant");
        expected =
          (match find "expected" with
          | `String ("success-unit" | "validator-failure" as s) -> s
          | _ -> fail "expected");
        input = parse_json (find "input");
        input_sha256 =
          (match find "input_sha256" with `String s -> s | _ -> fail "input_sha256");
      })
  | _ -> fail "semantic case shape"

let parse_abi_case : Yojson.Safe.t -> abi_case = function
  | `Assoc fields -> (
      let find key =
        match List.assoc_opt key fields with
        | Some value -> value
        | None -> fail ("missing field " ^ key)
      in
      {
        id = (match find "id" with `String s -> s | _ -> fail "id");
        policy =
          (match find "policy" with `String s -> s | _ -> fail "policy");
        variant =
          (match find "variant" with `String s -> s | _ -> fail "variant");
        expected =
          (match find "expected" with
          | `String ("success-unit" | "validator-failure" as s) -> s
          | _ -> fail "expected");
        input = parse_json (find "input");
        input_sha256 =
          (match find "input_sha256" with `String s -> s | _ -> fail "input_sha256");
      })
  | _ -> fail "abi case shape"

let load path =
  let text = In_channel.with_open_text path In_channel.input_all in
  Family_strict_json.check_no_duplicate_keys text;
  let json = Yojson.Safe.from_string text in
  match json with
  | `Assoc fields -> (
      let find key =
        match List.assoc_opt key fields with
        | Some value -> value
        | None -> fail ("missing field " ^ key)
      in
      {
        schema = (match find "schema" with `String s -> s | _ -> fail "schema");
        semantic_root =
          (match find "semantic_root" with `String s -> s | _ -> fail "semantic_root");
        semantic_cases =
          (match find "semantic_cases" with
          | `List items -> List.map parse_semantic_case items
          | _ -> fail "semantic_cases");
        abi_cases =
          (match find "abi_cases" with
          | `List items -> List.map parse_abi_case items
          | _ -> fail "abi_cases");
      }
      |> validate)
  | _ -> fail "root object expected"

let semantic_for_policy (cases : frozen_case list) (policy : string) :
    frozen_case list =
  List.filter (fun case -> case.policy = policy) cases

let abi_for_variant (cases : frozen_case list) (variant : string) :
    frozen_case list =
  List.filter (fun case -> case.variant = variant) cases
