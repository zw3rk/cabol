(* EP-PASCARD — lowering: checked locked program to CPS (M1).

   Assembly order follows the source: the ScriptContext shape, the
   ScriptInfo purpose cast, the TxOutRef check, the datum cast (Just
   decodes the record, Nothing and malformed data reject distinctly),
   the TxInfo shape, then the require legs in order, ending in accept.
   Every reject is a located [TError]; the backend's derived-locations
   path turns the spans into the source map. *)

module C = Cabol_cps.Cps_ast
module B = Cabol_backend
module P3 = Cabol_common.Plutus_v3
module D = Ep_decode
module U = Ep_units

let compare_le b ~left ~right ~reject next =
  let ck = D.fresh b "cle" in
  let cv = D.fresh b "clev" in
  C.TLetCont
    ( ck,
      [ cv ],
      C.TIf (D.v b cv, next, reject),
      C.TPrimApp (C.PLte, [ D.v b left; D.v b right ], ck) )

let decode_scalar b ~scalar ~d ~reject k =
  match scalar with
  | U.Bytes28 -> D.expect_bytes28 b ~d ~reject k
  | U.Int -> D.expect_int b ~d ~reject k

let lower ~filename (c : Ep_check.checked) : C.program =
  let b = D.make_builder ~filename in
  let located (span : Ep_syntax.span) term =
    C.TLocated (Ep_syntax.to_ast_loc span, term)
  in
  let rej span msg = located span (D.reject_t b msg) in
  let accept_term =
    located c.datum_span (B.Cps_builder.halt b.sp (D.unit_t b))
  in
  (* One require leg over the decoded datum/TxInfo fields. *)
  let leg_term ~datum_fields ~ti_fields next = function
    | Ep_check.Signer_present { beneficiary; span } -> (
        let index, scalar =
          match beneficiary with
          | Ep_check.Datum_field r -> (r.index, r.scalar)
        in
        D.proj_field b ~fields:datum_fields ~index (fun ben_d ->
            decode_scalar b ~scalar ~d:ben_d
              ~reject:
                (rej span
                   "pascard locked: malformed vesting datum (want Constr \
                    0 [28-byte beneficiary; int deadline])")
              (fun ben ->
                D.proj_field b ~fields:ti_fields
                  ~index:P3.TxInfo.signatories (fun sigs_d ->
                    D.expect_data_list b ~d:sigs_d
                      ~reject:
                        (rej span
                           "pascard locked: malformed signatories (want a \
                            Data list)")
                      (fun sigs ->
                        D.signatories_member b ~sigs_list:sigs ~key:ben
                          ~reject_malformed:
                            (rej span
                               "pascard locked: malformed signatory (want \
                                28-byte hashes)")
                          ~reject_absent:
                            (rej span
                               "pascard locked: datum beneficiary did not \
                                sign")
                          next)))))
    | Ep_check.Validity_after { deadline; span } -> (
        let index, scalar =
          match deadline with
          | Ep_check.Datum_field r -> (r.index, r.scalar)
        in
        D.proj_field b ~fields:datum_fields ~index (fun ddl_d ->
            decode_scalar b ~scalar ~d:ddl_d
              ~reject:
                (rej span
                   "pascard locked: malformed vesting datum (want Constr \
                    0 [28-byte beneficiary; int deadline])")
              (fun ddl ->
                D.proj_field b ~fields:ti_fields
                  ~index:P3.TxInfo.valid_range (fun range_d ->
                    D.with_effective_lower b ~range_d
                      ~reject_malformed:
                        (rej span
                           "pascard locked: malformed validity interval")
                      (fun eff ->
                        compare_le b ~left:ddl ~right:eff
                          ~reject:
                            (rej span
                               "pascard locked: validity starts before \
                                the datum deadline")
                          next)))))
  in
  (* M1 casts bind a spending script and a datum; the checker rejects
     every other shape before lowering. *)
  (match c.purpose with
  | U.Spending -> ()
  | _ -> failwith "ep_lower M1: only the SpendingScript cast lowers");
  let tag, arity = U.script_info_shape c.purpose in
  if arity <> 2 then failwith "ep_lower M1: purpose arity is not 2";
  let body =
    D.with_scriptcontext b ~ctx:c.ctx_var
      ~reject:
        (rej c.ctx_span
           "pascard locked: malformed ScriptContext (want Constr 0 with \
            3 fields)")
      (fun txinfo_d scriptinfo_d ->
        D.with_scriptinfo b ~scriptinfo_d ~tag ~arity
          ~reject:
            (rej c.purpose_span
               (Printf.sprintf
                  "pascard locked: ScriptInfo cast to PlutusV3.%s failed"
                  (U.purpose_type_name c.purpose)))
          (fun si_fields ->
            D.proj_field b ~fields:si_fields ~index:0 (fun ref_d ->
                D.proj_field b ~fields:si_fields ~index:1 (fun maybe_d ->
                    D.with_txoutref b ~ref_d
                      ~reject:
                        (rej c.purpose_span
                           "pascard locked: malformed TxOutRef (want \
                            Constr 0 [TxId bytes; index int])")
                      (fun () ->
                        D.with_datum_envelope b ~maybe_d
                          ~reject_nothing:
                            (rej c.datum_span
                               "pascard locked: datum is Nothing (absent)")
                          ~reject_malformed:
                            (rej c.datum_span
                               "pascard locked: malformed vesting datum \
                                envelope (want Just with one field)")
                          (fun datum_d ->
                            let record = c.datum_record in
                            D.with_datum_record b ~datum_d ~tag:0
                              ~arity:(List.length record.fields)
                              ~reject:
                                (rej c.datum_span
                                   "pascard locked: malformed vesting \
                                    datum (want Constr 0 [28-byte \
                                    beneficiary; int deadline])")
                              (fun datum_fields ->
                                D.with_txinfo b ~txinfo_d
                                  ~reject:
                                    (rej c.ctx_span
                                       "pascard locked: malformed TxInfo \
                                        (want Constr 0 with 16 fields)")
                                  (fun ti_fields ->
                                    List.fold_right
                                      (fun leg next ->
                                        leg_term ~datum_fields ~ti_fields
                                          next leg)
                                      c.legs accept_term))))))))
  in
  B.Cps_builder.program ~name:c.name ~params:[ c.ctx_var ] ~body ()
