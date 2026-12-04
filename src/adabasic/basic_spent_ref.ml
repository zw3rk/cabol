(** The AdaBasic spending boundary: the spent output reference.

    A SPENDING validator that reads its ScriptContext receives
    [ScriptInfo = Constr 1 [TxOutRef, Maybe Datum]] with
    [TxOutRef = Constr 0 [TxId bytes, index integer]]. This module owns the
    one explicit check of the TxOutRef, so every route that lowers a
    SPENDING CONTEXT validator applies the same rule (PasCard's typed
    [SpendingScript] cast checks the same shape in [Ep_lower]/[Ep_decode]):

    - the reference is Constr data (ChooseData), constructor tag 0, with
      exactly two fields;
    - field 0 is bytes data (no length check; PasCard has none);
    - field 1 is integer data.

    A reference failing those field checks ends in the script's reject
    path ([TError]). The envelope unwraps around them are less guarded:
    the context and ScriptInfo [unConstrData] steps kind-test their input
    only with [~fault_guards:true], and the context-field list walk (two
    tails and a head over field 2) plus the [si_fields] head assume a
    three-field context and a non-empty ScriptInfo, faulting a raw
    builtin on a short envelope. The prefix is still verdict-neutral on
    a context that is not a spending one: the ScriptInfo tag is tested
    explicitly, so a non-spending ScriptInfo reaches its own explicit
    purpose rejection. Lane 63r2: the narrowing route no longer applies
    this prefix — the fused payload gate proves the same reference law
    with null-proven steps — so the remaining callers are the GEN-7 core
    spending route and the other readers above, all with legacy walks. *)

module Builder = Cabol_backend.Cps_builder
module Cps = Cabol_cps.Cps_ast
module Pv3 = Cabol_common.Plutus_v3

(** The text of the explicit reject (a [TError]) of a malformed reference. *)
let reject_message = "AdaBasic spent output reference is malformed"

(* Every name bound or referenced anywhere in [t], so the generated binders
   cannot collide with the body they wrap. *)
let term_names (t : Cps.term) : (string, unit) Hashtbl.t =
  let seen = Hashtbl.create 64 in
  let add name = Hashtbl.replace seen name () in
  let rec walk = function
    | Cps.TLocated (_, term) -> walk term
    | Cps.TValue _ | Cps.TError _ -> ()
    | Cps.TVar x -> add x
    | Cps.TLet (x, a, b) -> add x; walk a; walk b
    | Cps.TLetCont (k, xs, a, b) ->
        add k; List.iter add xs; walk a; walk b
    | Cps.TApp (f, xs) -> walk f; List.iter walk xs
    | Cps.TContApp (k, xs) -> add k; List.iter walk xs
    | Cps.TPrimApp (_, xs, k) -> add k; List.iter walk xs
    | Cps.TIf (c, a, b) -> walk c; walk a; walk b
    | Cps.TSelect (term, _) -> walk term
    | Cps.THalt term -> walk term
  in
  walk t;
  seen

(* [with_reference ~fresh ~si_fields body]: [si_fields] is the field list of
   a ScriptInfo already proven to be Spending with exactly two fields (the
   decoder's own purpose check). Run [body] when its first field is a
   well-formed TxOutRef, else reject explicitly. [fresh] yields binder names
   unused in [body]. *)
let with_reference ?(fault = true) ?(d2_checks = false) ~(fresh : unit -> string)
    ~(si_fields : Cps.var) (body : Cps.term) : Cps.term =
  let sp = Builder.synthetic_span ~filename:"spent-ref-guard" () in
  let v = Builder.var sp in
  let int = Builder.int sp in
  let reject = Builder.error sp reject_message in
  (* [bind op args f]: run [op args], continue with its result in [f]. *)
  let bind op args f =
    let k = fresh () in
    let x = fresh () in
    Builder.letcont sp k [ x ] (f x) (Builder.prim sp op args k)
  in
  (* [when_eq x n then_]: [then_ ()] when integer [x] equals [n], else
     reject. *)
  let when_eq x n then_ =
    bind Cps.PEq [ v x; int n ] (fun ok ->
        Builder.if_ sp (v ok) (then_ ()) reject)
  in
  (* Data constructor discriminator (ChooseData, branch order constr, map,
     list, integer, bytes): the branches are booleans, true only for the
     wanted kind, so no integer comparison follows. *)
  let when_data_kind d want then_ =
    let branch i = Builder.bool sp (i = want) in
    bind Cps.PChooseData
      [ v d; branch 0; branch 1; branch 2; branch 3; branch 4; branch 5 ]
      (fun ok -> Builder.if_ sp (v ok) (then_ ()) reject)
  in
  let when_null xs then_ =
    bind Cps.PNullList [ v xs ] (fun n ->
        Builder.if_ sp (v n) (then_ ()) reject)
  in
  let when_not_null xs then_ =
    bind Cps.PNullList [ v xs ] (fun n ->
        Builder.if_ sp (v n) reject (then_ ()))
  in
  (* TxOutRef = Constr 0 [id: bytes; idx: integer], exactly two fields.
     The kind test on the reference itself is a fault guard (it sits
     immediately before unConstrData). The id and idx kind tests are not:
     nothing unwraps those fields, so dropping them would accept a bad
     reference. Tag 0 and the exact length stay either way. *)
  let from_pair pair =
    bind Cps.PFstPair [ v pair ] (fun tag ->
        when_eq tag 0 (fun () ->
            bind Cps.PSndPair [ v pair ] (fun fields ->
                when_not_null fields (fun () ->
                    bind Cps.PTailList [ v fields ] (fun t1 ->
                        when_not_null t1 (fun () ->
                            bind Cps.PTailList [ v t1 ] (fun t2 ->
                                when_null t2 (fun () ->
                                    bind Cps.PHeadList [ v fields ] (fun id ->
                                        when_data_kind id 4 (fun () ->
                                            bind Cps.PHeadList [ v t1 ]
                                              (fun idx ->
                                                when_data_kind idx 3
                                                  (fun () -> body))))))))))))
  in
  (* D2: null-prove the head as well, so an empty ScriptInfo rejects
     by name at -O0/-O1/-O2 instead of faulting the head builtin. *)
  let head_checked k =
    if d2_checks then
      bind Cps.PNullList [ v si_fields ] (fun n ->
          Builder.if_ sp (v n) reject
            (bind Cps.PHeadList [ v si_fields ] k))
    else bind Cps.PHeadList [ v si_fields ] k
  in
  if fault || d2_checks then
    head_checked (fun r ->
        when_data_kind r 0 (fun () ->
            bind Cps.PUnConstrData [ v r ] from_pair))
  else head_checked (fun r -> bind Cps.PUnConstrData [ v r ] from_pair)

(* A name supply whose names occur nowhere in [taken]. *)
let supply_avoiding (taken : (string, unit) Hashtbl.t) : unit -> string =
  let counter = ref 0 in
  let rec fresh () =
    let name = Printf.sprintf "sr%d" !counter in
    incr counter;
    if Hashtbl.mem taken name then fresh ()
    else (Hashtbl.add taken name (); name)
  in
  fresh

(** [guard ~context_var body] runs [body] only when ScriptContext field 2 is a
    Spending ScriptInfo whose first field is a well-formed TxOutRef (Constr 0
    with exactly [bytes; integer]); otherwise the script rejects explicitly.
    [context_var] is the program's ScriptContext binder. [gated] (default
    false) says the body already sits inside the shared purpose gate, which
    has proven the ScriptInfo tag and arity, so the tag test is skipped.
    [fault_guards] (default false) kind-tests the context and the
    ScriptInfo before their unwraps, so a non-constructor there ends in
    the explicit reject instead of faulting a builtin (the list steps
    stay raw either way). Lane 63r2: no spending route passes [true]
    today — the narrowing route relies on the fused payload gate's
    envelope checks instead, and GEN-7 core spending keeps the legacy
    walks — so the flag only matters to a future caller that nests a
    fused gate inside this prefix again. *)
let guard ?(gated = false) ?(fault_guards = false) ?(d2_checks = false) ~context_var
    (body : Cps.term) : Cps.term =
  let taken = term_names body in
  Hashtbl.replace taken context_var ();
  let fresh = supply_avoiding taken in
  let sp = Builder.synthetic_span ~filename:"spent-ref-guard" () in
  let v = Builder.var sp in
  let reject = Builder.error sp reject_message in
  let bind op args f =
    let k = fresh () in
    let x = fresh () in
    Builder.letcont sp k [ x ] (f x) (Builder.prim sp op args k)
  in
  (* ScriptContext field 2 is the ScriptInfo; only a Spending one carries a
     TxOutRef. Any other tag is rejected explicitly, as the purpose gate
     would. *)
  (* Lane 63: with [fault_guards], kind-test the context and the
     ScriptInfo before their unwraps, so a non-constructor there ends in
     the explicit reject instead of faulting a builtin. The fused payload
     gate runs inside this prefix (it used to run outside it), so without
     these probes a malformed ScriptInfo would fault here before the
     gate's named checks run. Without [fault_guards] the raw walks stand
     unchanged. *)
  let when_data_kind d want then_ =
    let branch i = Builder.bool sp (i = want) in
    bind Cps.PChooseData
      [ v d; branch 0; branch 1; branch 2; branch 3; branch 4; branch 5 ]
      (fun ok -> Builder.if_ sp (v ok) (then_ ()) reject)
  in
  let uncons_ctx k =
    if fault_guards || d2_checks then
      when_data_kind context_var 0 (fun () ->
          bind Cps.PUnConstrData [ v context_var ] k)
    else bind Cps.PUnConstrData [ v context_var ] k
  in
  let uncons_si si k =
    if fault_guards || d2_checks then
      when_data_kind si 0 (fun () -> bind Cps.PUnConstrData [ v si ] k)
    else bind Cps.PUnConstrData [ v si ] k
  in
  (* D2: null-prove the context-field walk, so a short context rejects
     by name at -O0/-O1/-O2 instead of faulting a tail/head builtin.
     At default/O3 the raw steps stand. *)
  let nonempty xs k =
    if d2_checks then
      bind Cps.PNullList [ v xs ] (fun n ->
          Builder.if_ sp (v n) reject (k ()))
    else k ()
  in
  uncons_ctx (fun ctx_pair ->
      bind Cps.PSndPair [ v ctx_pair ] (fun ctx_fields ->
          nonempty ctx_fields (fun () ->
              bind Cps.PTailList [ v ctx_fields ] (fun t1 ->
                  nonempty t1 (fun () ->
                      bind Cps.PTailList [ v t1 ] (fun t2 ->
                          nonempty t2 (fun () ->
                              bind Cps.PHeadList [ v t2 ] (fun si ->
                                  uncons_si si (fun si_pair ->
                                  if gated then
                                    bind Cps.PSndPair [ v si_pair ]
                                      (fun si_fields ->
                                        with_reference ~d2_checks ~fresh
                                          ~si_fields body)
                                  else
                                    bind Cps.PFstPair [ v si_pair ]
                                      (fun si_tag ->
                                        bind Cps.PEq
                                          [ v si_tag;
                                            Builder.int sp
                                              Pv3.ScriptInfo.spending_tag
                                          ]
                                          (fun is_spending ->
                                            Builder.if_ sp (v is_spending)
                                              (bind Cps.PSndPair [ v si_pair ]
                                                 (fun si_fields ->
                                                   with_reference ~d2_checks
                                                     ~fresh ~si_fields body))
                                              reject)))))))))))
