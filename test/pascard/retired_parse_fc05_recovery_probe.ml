(* Negative installed-API probe: Surface_bridge.parse_fc05_recovery must not
   exist on the installed [cabol.pascard] CMI. After the repair this file
   must fail to compile against install in both bytecode and native mode.
   Do not "fix" this probe by restoring the retired symbol. *)

let _ = Cabol_pascard.Surface_bridge.parse_fc05_recovery

let () =
  let _ =
    Cabol_pascard.Surface_bridge.parse_fc05_recovery
      ~filename:"retired.pascard"
      "program CanonicalRecoveryVault;\nbegin\n  accept\nend.\n"
  in
  print_endline "parse_fc05_recovery unexpectedly compiled"
