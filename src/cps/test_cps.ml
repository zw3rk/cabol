(** Test program for CPS transformation *)

open Cabol_parser
open Cabol_cps

let test_file filename =
  Printf.printf "=== Testing CPS transformation for %s ===\n" filename;

  match Parse.parse_file filename with
  | Ok ast ->
      Printf.printf "✓ Parsed successfully\n";

      (* Transform to CPS *)
      let cps_prog = match Cabol_cir.lower_cps ~source_path:ast.identification.loc.filename
          ~policy:Cabol_common.Check_policy.all_on ast with
      | Ok cps -> cps
      | Error ds -> failwith (String.concat "\n" (List.map Cabol_backend.Diagnostic.to_string ds)) in

      (* Print CPS program *)
      Printf.printf "\nCPS Form:\n";
      Cps_pp.pp_program Format.std_formatter cps_prog;
      Printf.printf "\n\n"
  | Error err -> Printf.printf "✗ Parse error: %s\n" (Parse.format_error err)

let () =
  (* L9: default path is now rooted at the workspace so the smoke works
     from any cwd, matching how the dune-invoked tests resolve deps. *)
  if Array.length Sys.argv > 1 then test_file Sys.argv.(1)
  else begin
    let root =
      try Sys.getenv "PWD" with Sys_error _ -> Sys.getcwd ()
    in
    test_file (Filename.concat root "test/contracts/tiny.cabol")
  end
