(** Test program for CPS transformation *)

open Cabol_parser
open Cabol_cps

let test_file filename =
  Printf.printf "=== Testing CPS transformation for %s ===\n" filename;
  
  match Parse.parse_file filename with
  | Ok ast ->
      Printf.printf "✓ Parsed successfully\n";
      
      (* Transform to CPS *)
      let cps_prog = Transform.transform_program ast in
      
      (* Print CPS program *)
      Printf.printf "\nCPS Form:\n";
      Cps_pp.pp_program Format.std_formatter cps_prog;
      Printf.printf "\n\n"
      
  | Error err ->
      Printf.printf "✗ Parse error: %s\n" (Parse.format_error err)

let () =
  if Array.length Sys.argv > 1 then
    test_file Sys.argv.(1)
  else
    test_file "test/contracts/tiny.cabol"