open Cabol_midnight

let source declarations body = Printf.sprintf {|IDENTIFICATION DIVISION.
CONTRACT-ID. NAME-CHECK.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
 COMPILER-TARGET. MIDNIGHT-ZKIR-V1.
DATA DIVISION.
WORKING-STORAGE SECTION.
%s
PROCEDURE DIVISION.
%s
END CONTRACT NAME-CHECK.
|} declarations body

let lower text =
  match Cabol_parser.Parse.parse_string ~filename:"names.cabol" text with
  | Ok p -> Midnight_ir.lower_program p
  | Error e -> failwith (Cabol_parser.Parse.format_error e)

let require label condition = if not condition then failwith label
let collision (ir : Midnight_ir.t) = List.exists (fun (d : Midnight_ir.diagnostic) ->
    d.code = "MIDNIGHT-NAME-001") ir.Midnight_ir.diagnostics
let () =
  let cases = [
    "entry hyphen/underscore", source "" "ENTRY-POINT A-B. EXIT-CIRCUIT.\nENTRY-POINT A_B. EXIT-CIRCUIT.";
    "declaration hyphen/underscore", source "01 A-B PIC 9.\n01 A_B PIC 9." "ENTRY-POINT RUN. EXIT-CIRCUIT.";
    "punctuation callback", source "" "ENTRY-POINT RUN. CALL \"A!\". CALL \"A\". EXIT-CIRCUIT.";
    "keyword callback", source "" "ENTRY-POINT RUN. CALL \"IF\". CALL \"IF_\". EXIT-CIRCUIT.";
    "group flattening", source "01 LEFT-GROUP.\n 05 ITEM PIC 9.\n01 RIGHT-GROUP.\n 05 ITEM PIC 9.\n01 LEFT-GROUP-ITEM PIC 9." "ENTRY-POINT RUN. EXIT-CIRCUIT.";
  ] in
  let results = List.map (fun (label,text) ->
      let ir = lower text in
      let rejected = collision ir in
      Printf.printf "%s: name rejection=%b; error count=%d\n%!" label rejected
        (List.length (List.filter (fun (d : Midnight_ir.diagnostic) -> d.severity = Error) ir.diagnostics));
      (label, rejected)) cases in
  List.iter (fun (label,rejected) -> require (label ^ " must be refused") rejected) results;
  let valid = lower (source "01 LEFT-GROUP.\n 05 ITEM PIC 9.\n01 RIGHT-GROUP.\n 05 ITEM PIC 9." "ENTRY-POINT RUN. CALL \"IF\". CALL \"IF\". EXIT-CIRCUIT.") in
  require "qualified groups and repeated identical callback stay valid" (not (collision valid));
  require "distinct emitted grouped names" (List.map (fun (d : Midnight_ir.declaration) -> d.compact_name) valid.declarations = ["left_group_item"; "right_group_item"]);
  let ir = lower (source "" "ENTRY-POINT POST-MESSAGE. EXIT-CIRCUIT.") in
  let abi = Backend.midnight_abi_json ~backend_mode:Backend.Official_direct_zkir ir in
  require "source alias must select actual ABI circuit" (Option.is_some (Input_adapter.find_adapter_circuit abi "post-message"));
  require "runtime alias must select ABI circuit" (Option.is_some (Input_adapter.find_adapter_circuit abi "POST_MESSAGE"));
  require "unknown aliases must not be sanitized" (Option.is_none (Input_adapter.find_adapter_circuit abi "post message"));
  let ambiguous = { ir with circuits = ir.circuits @ ir.circuits } in
  require "ambiguous IR entry refuses first-match lookup" (Option.is_none (Input_adapter.find_entry ambiguous "POST-MESSAGE"));
  print_endline "Midnight source collision and ABI alias tests passed"
