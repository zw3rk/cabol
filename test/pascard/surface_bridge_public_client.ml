(* Test-only external installed-library client for public Surface_bridge.
   Built against [cabol.pascard] after [dune build @install].
   Pins the approved public values only: error_to_string, of_v2_string,
   of_v2_bridged. Must not mention of_string or parse_fc05_recovery. *)

module B = Cabol_pascard.Surface_bridge
module S = Cabol_pascard.Surface_ast

let (_ : B.error -> string) = B.error_to_string

let (_ :
      ?filename:string -> string -> (S.v2_program, B.error) result) =
  B.of_v2_string

let (_ :
      ?filename:string -> string -> (B.v2_bridged, B.error) result) =
  B.of_v2_bridged

let source =
  "program CanonicalClaimV2;\n\
   params Context\n\
   begin\n\
   \  require Context.Tx.SignedBy(ben);\n\
   \  require Context.Validity.StartsAtOrAfter(1000);\n\
   \  require Context.Tx.ValuePaidToAtLeast(ben, 40);\n\
   \  accept\n\
   end.\n"

let () =
  match B.of_v2_string ~filename:"surface_bridge_public_client.pascard" source with
  | Error error ->
      prerr_endline (B.error_to_string error);
      exit 1
  | Ok program ->
      if String.equal program.name.S.spelling "CanonicalClaimV2" then
        print_endline "surface_bridge public of_v2_string ok"
      else (
        prerr_endline "surface_bridge public client: unexpected program name";
        exit 1)
