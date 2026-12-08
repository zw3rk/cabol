(** Wave 3d-3 batch b1: list-valued deployment parameters.

    [PARAMETER Xs AS LIST OF ByteString] is applied from the deployment
    sidecar (a JSON array of hex strings; the CLI turns it into
    [Uplc_ast.DataList [B ..]]). A payee-style validator folds over the
    list with [FOR EACH], so an instance of any length serves, not an
    unrolled bound. Every program compiles at [-O3] and at labelled [-O1]
    and runs under the pinned [pluc]. *)

open OUnit2
open Ab_support

let wrap body =
  "CONTRACT T\nTARGET Cardano.PlutusV3\n" ^ body ^ "\nEND CONTRACT\n"

let range_any = interval (bound neginf true) (bound posinf true)

let key c = Bytes.make 28 c

(* Closed payee set plus "every payee is paid": a nested fold of the
   outputs inside a fold of the parameter list. *)
let src =
  wrap
    {|
VALIDATOR Split SPENDING CONTEXT Ctx
  PARAMETER Payees AS LIST OF ByteString
  FOR EACH Out IN Ctx.Outputs
    DIM Known AS Boolean = FALSE
    FOR EACH P IN Payees
      IF OUTPUT_PAYS_PKH(Out, P) THEN
        Known = TRUE
      END IF
    NEXT P
    REQUIRE Known
  NEXT Out
  DIM Paid AS Integer = 0
  FOR EACH P IN Payees
    FOR EACH Out IN Ctx.Outputs
      IF OUTPUT_PAYS_PKH(Out, P) THEN
        Paid = Paid + 1
      END IF
    NEXT Out
  NEXT P
  REQUIRE Paid = LIST_LEN(Payees)
  ACCEPT
END VALIDATOR|}

let spend outputs =
  ctx_of ~inputs:[ spent_input ] ~outputs ~range:range_any ~sigs:[]
    ~redeemer:(uI 0)
    ~scriptinfo:(scriptinfo_spending spent_ref (uI 0))
    ()

let pay c = txout (addr_pkh (key c)) 1_000_000 [] None

let payees cs = [ ("payees", uL (List.map (fun c -> uB (key c)) cs)) ]

let test_any_length _ =
  List.iter
    (fun n ->
      let cs = List.init n (fun i -> Char.chr (Char.code 'a' + i)) in
      let p =
        progs ~params:(payees cs) ~filename:(Printf.sprintf "split%d.abas" n) src
      in
      check_accept ~label:(Printf.sprintf "%d payees all paid" n) p
        (spend (List.map pay cs));
      check_reject ~label:(Printf.sprintf "%d payees plus a stranger" n) p
        (spend (List.map pay cs @ [ pay 'z' ]));
      if n > 0 then
        check_reject ~label:(Printf.sprintf "%d payees, last unpaid" n) p
          (spend (List.map pay (List.filteri (fun i _ -> i < n - 1) cs))))
    [ 0; 1; 2; 12 ]

let suite =
  "adabasic_w3d3_b1" >::: [ "list-parameter-any-length" >:: test_any_length ]

let () = run_test_tt_main suite
