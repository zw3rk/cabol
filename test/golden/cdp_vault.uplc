(program 1.0.0
[(lam f_ifThenElse
   [(lam f_mkCons
      [(lam f_headList
         [(lam f_tailList
            [(lam f_fstPair
               [(lam f_sndPair
                  [(lam Z
                     (lam ctx
                       [(lam v3_ctx_fields
                          [(lam VAULT_CONTEXT
                             [(lam v3_ctx_tail1
                                [(lam VAULT_REDEEMER
                                   [(lam VAULT_DATUM
                                      [Z
                                        (lam ri_self_652
                                          (lam ri_lst_653
                                            (force
                                              [f_ifThenElse
                                                [(force (builtin nullList))
                                                  ri_lst_653]
                                                (delay (error))
                                                (delay
                                                  [(lam ri_to_flds_661
                                                     [(lam ri_cred_664
                                                        (force
                                                          [f_ifThenElse
                                                            [(builtin equalsInteger)
                                                              [f_fstPair
                                                                [(builtin unConstrData)
                                                                  ri_cred_664]]
                                                              (con integer 1)]
                                                            (delay
                                                              (force
                                                                [f_ifThenElse
                                                                  [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ri_cred_664]]]]
                                                                    (con bytestring #cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd)]
                                                                  (delay
                                                                    [(lam ri_dwd_676
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ri_dwd_676]]
                                                                    (con integer 2)]
                                                                    (delay
                                                                    [(lam VAULT_SCRIPT
                                                                    [(lam WS_CUR_COLL_uw_609
                                                                    [(lam WS_CUR_DEBT_uw_611
                                                                    [(lam WS_CUR_PRICE_uw_613
                                                                    [(lam WS_AMOUNT_uw_615
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_REDEEMER]]]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam ignore_135
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_AMOUNT_uw_615]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam ash_pc_51
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_51]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_51]]]
                                                                    VAULT_SCRIPT]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_DATUM]]]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    [(builtin addInteger)
                                                                    WS_CUR_COLL_uw_609
                                                                    WS_AMOUNT_uw_615]]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    WS_CUR_DEBT_uw_611]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_DATUM]]]]]]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]]]]]])]))
                                                                    [Z
                                                                    (lam self
                                                                    (lam sigs_1
                                                                    (lam pkh_2
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_1]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    sigs_1]
                                                                    pkh_2]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [self
                                                                    [f_tailList
                                                                    sigs_1]
                                                                    pkh_2])]))]))))
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]]]]
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_DATUM]]]]])
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_REDEEMER]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam ignore_294
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_AMOUNT_uw_615]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    WS_CUR_COLL_uw_609
                                                                    WS_AMOUNT_uw_615]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_COLL
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin multiplyInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_NEW_COLL
                                                                    WS_CUR_PRICE_uw_613]
                                                                    (con integer 10000)]
                                                                    [(builtin multiplyInteger)
                                                                    [(builtin multiplyInteger)
                                                                    (con integer 15000)
                                                                    WS_CUR_DEBT_uw_611]
                                                                    (con integer 1000000)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam ash_pc_210
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_210]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_210]]]
                                                                    VAULT_SCRIPT]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_DATUM]]]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    WS_NEW_COLL]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    WS_CUR_DEBT_uw_611]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_DATUM]]]]]]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]]]]]])]))
                                                                    [(builtin subtractInteger)
                                                                    WS_CUR_COLL_uw_609
                                                                    WS_AMOUNT_uw_615]])]))]))
                                                                    [Z
                                                                    (lam self
                                                                    (lam sigs_136
                                                                    (lam pkh_137
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_136]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    sigs_136]
                                                                    pkh_137]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [self
                                                                    [f_tailList
                                                                    sigs_136]
                                                                    pkh_137])]))]))))
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]]]]
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_DATUM]]]]])
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_REDEEMER]]]]
                                                                    (con integer 2)]
                                                                    (delay
                                                                    [(lam ignore_449
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_AMOUNT_uw_615]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_NEW_DEBT
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin multiplyInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_CUR_COLL_uw_609
                                                                    WS_CUR_PRICE_uw_613]
                                                                    (con integer 10000)]
                                                                    [(builtin multiplyInteger)
                                                                    [(builtin multiplyInteger)
                                                                    (con integer 15000)
                                                                    WS_NEW_DEBT]
                                                                    (con integer 1000000)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam ash_pc_365
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_365]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_365]]]
                                                                    VAULT_SCRIPT]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_DATUM]]]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    WS_CUR_COLL_uw_609]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    WS_NEW_DEBT]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_DATUM]]]]]]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]]]]]])]))
                                                                    [(builtin addInteger)
                                                                    WS_CUR_DEBT_uw_611
                                                                    WS_AMOUNT_uw_615]])]))
                                                                    [Z
                                                                    (lam self
                                                                    (lam sigs_295
                                                                    (lam pkh_296
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_295]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    sigs_295]
                                                                    pkh_296]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [self
                                                                    [f_tailList
                                                                    sigs_295]
                                                                    pkh_296])]))]))))
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]]]]
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_DATUM]]]]])
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_REDEEMER]]]]
                                                                    (con integer 3)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_AMOUNT_uw_615]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    WS_CUR_DEBT_uw_611
                                                                    WS_AMOUNT_uw_615]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam ash_pc_471
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_471]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_471]]]
                                                                    VAULT_SCRIPT]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_DATUM]]]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    WS_CUR_COLL_uw_609]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    [(builtin subtractInteger)
                                                                    WS_CUR_DEBT_uw_611
                                                                    WS_AMOUNT_uw_615]]
                                                                    [f_mkCons
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_DATUM]]]]]]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]]]]]])]))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_REDEEMER]]]]
                                                                    (con integer 4)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin multiplyInteger)
                                                                    [(builtin multiplyInteger)
                                                                    WS_CUR_COLL_uw_609
                                                                    WS_CUR_PRICE_uw_613]
                                                                    (con integer 10000)]
                                                                    [(builtin multiplyInteger)
                                                                    [(builtin multiplyInteger)
                                                                    (con integer 13000)
                                                                    WS_CUR_DEBT_uw_611]
                                                                    (con integer 1000000)]]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_REDEEMER]]]]
                                                                    (con integer 5)]
                                                                    (delay
                                                                    [Z
                                                                    (lam self
                                                                    (lam sigs_576
                                                                    (lam pkh_577
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(force
                                                                    (builtin nullList))
                                                                    sigs_576]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    sigs_576]
                                                                    pkh_577]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [self
                                                                    [f_tailList
                                                                    sigs_576]
                                                                    pkh_577])]))]))))
                                                                    [(builtin unListData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]]]]
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_DATUM]]]])
                                                                    (delay
                                                                    (error))]))]))]))]))]))]))
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_REDEEMER]]]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ri_dwd_676]]]]]]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_DATUM]]]]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_DATUM]]]]]])
                                                                    [(builtin bData)
                                                                    (con bytestring #deaddeaddeaddeaddeaddeaddeaddeaddeaddeaddeaddeaddeaddead)]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    ri_to_flds_661]]]])
                                                                  (delay
                                                                    [ri_self_652
                                                                    [f_tailList
                                                                    ri_lst_653]])]))
                                                            (delay
                                                              [ri_self_652
                                                                [f_tailList
                                                                  ri_lst_653]])]))
                                                       [f_headList
                                                         [f_sndPair
                                                           [(builtin unConstrData)
                                                             [f_headList
                                                               ri_to_flds_661]]]]])
                                                    [f_sndPair
                                                      [(builtin unConstrData)
                                                        [f_headList
                                                          [f_tailList
                                                            [f_sndPair
                                                              [(builtin unConstrData)
                                                                [f_headList
                                                                  ri_lst_653]]]]]]]])])))
                                        [(builtin unListData)
                                          [f_headList
                                            [f_tailList
                                              [f_sndPair
                                                [(builtin unConstrData)
                                                  VAULT_CONTEXT]]]]]])
                                     [f_headList
                                       [f_sndPair
                                         [(builtin unConstrData)
                                           [f_headList
                                             [f_tailList
                                               [f_sndPair
                                                 [(builtin unConstrData)
                                                   [f_headList
                                                     [f_tailList v3_ctx_tail1]]]]]]]]]])
                                  [f_headList v3_ctx_tail1]])
                               [f_tailList v3_ctx_fields]])
                            [f_headList v3_ctx_fields]])
                         [f_sndPair [(builtin unConstrData) ctx]]]))
                    (lam f
                      [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin tailList))])
        (force (builtin headList))])
     (force (builtin mkCons))])
  (force (builtin ifThenElse))])