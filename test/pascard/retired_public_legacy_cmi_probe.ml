(* Negative installed-API probe for remaining public legacy compile/parse
   CMIs. After the repair this file must fail to compile against installed
   [cabol.pascard] in both bytecode and native mode. *)

let _ = Cabol_pascard.Pascard.compile_source_v1

let _ = Cabol_pascard.Pascard.compile_file_v1

let _ = Cabol_pascard.Pascard.compile_surface_claim_when

let _ = Cabol_pascard.Pascard.eval_surface_claim_when

let _ = Cabol_pascard.Pascard.Parse.of_string

let _ = Cabol_pascard.Parse.of_string

let _ = Cabol_pascard.Parse.menhir_of_string

let _ = Cabol_pascard.Surface_bridge.of_string

let _ = Cabol_pascard.Vesting_portfolio.build

let _ = Cabol_pascard.Parser.main

let _ = Cabol_pascard.Lexer.token

let () =
  let _ =
    Cabol_pascard.Surface_bridge.of_string
      "program CanonicalClaimV2;\nparams Context\nbegin\n  accept\nend.\n"
  in
  let _ = Cabol_pascard.Vesting_portfolio.build () in
  print_endline "public legacy CMIs unexpectedly compiled"
