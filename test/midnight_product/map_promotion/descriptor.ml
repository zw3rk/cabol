(* Test-only bridge to the exact production package validator result.
   Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0 *)
let () =
  match Array.to_list Sys.argv with
  | [_; root] ->
      (match Cabol_midnight.Direct_package_check.check ~root with
       | Ok descriptor ->
           Yojson.Safe.to_channel stdout descriptor;
           output_char stdout '\n';
           flush stdout
       | Error error ->
           Printf.eprintf "descriptor-check failed: %s\n%!" error.code;
           exit 2)
  | _ ->
      Printf.eprintf "usage: descriptor BUNDLE\n%!";
      exit 2
