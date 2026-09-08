(* OX-B05: exact pre-repair Fc05_cps.program call boundary.
   Built only against the installed cabol.karda package. *)

let () =
  match
    Cabol_karda.Fc05_cps.program ~name:"ox-b05-api"
      ~output_pairs:[ (1, 5) ] ~signer_pairs:[ (1, 1) ] ~action_tag:1
      ~amount:5 ~deadline:10 ~validity_from:10 ~reject_message:"reject"
  with
  | Ok _ -> print_endline "ox_b05 Fc05_cps API compatible"
  | Error message -> failwith message
