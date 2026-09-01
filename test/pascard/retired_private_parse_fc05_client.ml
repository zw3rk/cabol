(* Negative installed-tree client. Even with the installed [.private]
   directory on [-I], the retired FC05 recovery parser must not compile or
   link. *)

let source =
  "program CanonicalRecoveryVault;\n\
   params Context\n\
   purpose spending\n\
   type RecoveryAction = (Claim, Cancel);\n\
   begin\n\
   \  case Context.Redeemer of\n\
   \  Claim: begin\n\
   \    require Context.Tx.SignedBy(beneficiary);\n\
   \    require Context.Validity.StartsAtOrAfter(1000);\n\
   \    require Context.Tx.ValuePaidToAtLeast(beneficiary, 40);\n\
   \    accept\n\
   \  end;\n\
   \  Cancel: begin\n\
   \    require Context.Tx.SignedBy(custodian);\n\
   \    accept\n\
   \  end\n\
   end\n\
   end.\n"

let () =
  match
    Cabol_pascard__Parse.parse_fc05_recovery
      ~filename:"private-fc05.pascard" source
  with
  | Ok _ -> print_endline "private-parse-ok"
  | Error error ->
      prerr_endline (Cabol_pascard.Surface_bridge.error_to_string error);
      exit 1
