(** reg_C11 — packet DEF-C-11: [Type_expansion.expand_data_entry] did not
    recurse into subordinates.

    Original repro: only the top-level entry's blockchain usage was
    expanded to (picture, usage); a nested "05 X USAGE PKH …" kept
    [usage = Some (Blockchain PKH)] and [picture = None], so downstream
    checks that only run on expanded entries (e.g. the PIC-width/VALUE
    check in cps/transform.ml) silently skipped them.

    + after expand_program, a nested USAGE PKH subordinate carries the
      expanded picture "X(56)" and usage None;
    − the top-level expansion behavior is unchanged. *)

open OUnit2
open Cabol_common
open Cabol_common.Ast

let parse prog =
  match Cabol_parser.Parse.parse_string ~filename:"reg-c11.cabol" prog with
  | Ok p -> p
  | Error e -> assert_failure ("parse: " ^ Cabol_parser.Parse.format_error e)

let rec find_subordinate name entries =
  match entries with
  | [] -> None
  | entry :: rest -> (
    match entry.node with
    | DataDescription desc when String.uppercase_ascii desc.name = name ->
        Some desc
    | DataDescription desc -> (
      match find_subordinate name desc.subordinates with
      | Some _ as found -> found
      | None -> find_subordinate name rest)
    | ConditionName _ -> find_subordinate name rest)

let test_nested_blockchain_usage_expands _ =
  let program =
    parse
      {|
IDENTIFICATION DIVISION.
CONTRACT-ID. reg-c11.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-GROUP.
   05 WS-INNER USAGE PKH.
01 WS-TOP USAGE PKH.

PROCEDURE DIVISION.
    MAIN.
        GO-BACK.

END CONTRACT reg-c11.
|}
  in
  let expanded = Type_expansion.expand_program program in
  (* Nested subordinate must be expanded … *)
  (match find_subordinate "WS-INNER" expanded.data.node.working_storage with
   | None -> assert_failure "WS-INNER not found after expansion"
   | Some desc ->
       assert_equal ~printer:(fun o -> match o with Some s -> s | None -> "<none>")
         (Some "X(56)") desc.picture
         ~msg:"DEF-C-11: nested USAGE PKH subordinate was not expanded";
       (match desc.usage with
        | Some (Blockchain _) ->
            assert_failure
              "DEF-C-11: nested subordinate still carries a blockchain usage"
        | _ -> ()));
  (* … while the top-level path keeps working. *)
  (match find_subordinate "WS-TOP" expanded.data.node.working_storage with
   | None -> assert_failure "WS-TOP not found after expansion"
   | Some desc ->
       assert_equal ~printer:(fun o -> match o with Some s -> s | None -> "<none>")
         (Some "X(56)") desc.picture)

let () =
  run_test_tt_main
    ("reg-c11-usage-expansion-recursion"
    >::: [
           "nested USAGE PKH subordinate expands"
           >:: test_nested_blockchain_usage_expands;
         ])
