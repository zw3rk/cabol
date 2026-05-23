(program 1.0.0
[(lam f_ifThenElse
   [(lam f_mkCons
      [(lam f_headList
         [(lam f_tailList
            [(lam f_nullList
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
                                           (lam ri_self_1002
                                             (lam ri_lst_1003
                                               (force
                                                 [f_ifThenElse
                                                   [f_nullList ri_lst_1003]
                                                   (delay (error))
                                                   (delay
                                                     [(lam ri_to_flds_1011
                                                        [(lam ri_cred_1014
                                                           (force
                                                             [f_ifThenElse
                                                               [(builtin equalsInteger)
                                                                 [f_fstPair
                                                                   [(builtin unConstrData)
                                                                    ri_cred_1014]]
                                                                 (con integer 1)]
                                                               (delay
                                                                 (force
                                                                   [f_ifThenElse
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ri_cred_1014]]]]
                                                                    (con bytestring #cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd)]
                                                                    (delay
                                                                    [(lam ri_dwd_1026
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ri_dwd_1026]]
                                                                    (con integer 2)]
                                                                    (delay
                                                                    [(lam VAULT_SCRIPT
                                                                    [(lam IUSD_POLICY
                                                                    [(lam WS_CUR_COLL_uw_958
                                                                    [(lam WS_CUR_DEBT_uw_960
                                                                    [(lam WS_CUR_PRICE_uw_962
                                                                    [(lam WS_AMOUNT_uw_964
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
                                                                    [(lam ignore_191
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_AMOUNT_uw_964]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_78
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_78]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_80
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_80]
                                                                    IUSD_POLICY]
                                                                    (delay
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_64
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_64]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_66
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_66]
                                                                    [(builtin bData)
                                                                    (con bytestring #69555344)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_66]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_64]])]))
                                                                    [f_headList
                                                                    lookup_lst_64]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair
                                                                    lookup_head_p_80]]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_78]])]))
                                                                    [f_headList
                                                                    lookup_lst_78]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam ash_pc_107
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_107]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_107]]]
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
                                                                    WS_CUR_COLL_uw_958
                                                                    WS_AMOUNT_uw_964]]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    WS_CUR_DEBT_uw_960]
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
                                                                    [Z
                                                                    (lam self
                                                                    (lam sigs_1
                                                                    (lam pkh_2
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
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
                                                                    [(lam ignore_406
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_AMOUNT_uw_964]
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
                                                                    WS_CUR_COLL_uw_958
                                                                    WS_AMOUNT_uw_964]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_273
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_273]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_275
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_275]
                                                                    IUSD_POLICY]
                                                                    (delay
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_259
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_259]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_261
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_261]
                                                                    [(builtin bData)
                                                                    (con bytestring #69555344)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_261]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_259]])]))
                                                                    [f_headList
                                                                    lookup_lst_259]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair
                                                                    lookup_head_p_275]]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_273]])]))
                                                                    [f_headList
                                                                    lookup_lst_273]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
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
                                                                    WS_CUR_PRICE_uw_962]
                                                                    (con integer 10000)]
                                                                    [(builtin multiplyInteger)
                                                                    [(builtin multiplyInteger)
                                                                    (con integer 15000)
                                                                    WS_CUR_DEBT_uw_960]
                                                                    (con integer 1000000)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam ash_pc_322
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_322]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_322]]]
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
                                                                    WS_CUR_DEBT_uw_960]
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
                                                                    WS_CUR_COLL_uw_958
                                                                    WS_AMOUNT_uw_964]])]))]))]))
                                                                    [Z
                                                                    (lam self
                                                                    (lam sigs_192
                                                                    (lam pkh_193
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    sigs_192]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    sigs_192]
                                                                    pkh_193]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [self
                                                                    [f_tailList
                                                                    sigs_192]
                                                                    pkh_193])]))]))))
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
                                                                    [(lam ignore_617
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    WS_AMOUNT_uw_964]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_484
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_484]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_486
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_486]
                                                                    IUSD_POLICY]
                                                                    (delay
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_470
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_470]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_472
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_472]
                                                                    [(builtin bData)
                                                                    (con bytestring #69555344)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_472]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_470]])]))
                                                                    [f_headList
                                                                    lookup_lst_470]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair
                                                                    lookup_head_p_486]]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_484]])]))
                                                                    [f_headList
                                                                    lookup_lst_484]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]
                                                                    WS_AMOUNT_uw_964]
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
                                                                    WS_CUR_COLL_uw_958
                                                                    WS_CUR_PRICE_uw_962]
                                                                    (con integer 10000)]
                                                                    [(builtin multiplyInteger)
                                                                    [(builtin multiplyInteger)
                                                                    (con integer 15000)
                                                                    WS_NEW_DEBT]
                                                                    (con integer 1000000)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam ash_pc_533
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_533]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_533]]]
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
                                                                    WS_CUR_COLL_uw_958]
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
                                                                    WS_CUR_DEBT_uw_960
                                                                    WS_AMOUNT_uw_964]])]))]))
                                                                    [Z
                                                                    (lam self
                                                                    (lam sigs_407
                                                                    (lam pkh_408
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    sigs_407]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    sigs_407]
                                                                    pkh_408]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [self
                                                                    [f_tailList
                                                                    sigs_407]
                                                                    pkh_408])]))]))))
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
                                                                    WS_AMOUNT_uw_964]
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
                                                                    WS_CUR_DEBT_uw_960
                                                                    WS_AMOUNT_uw_964]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [(builtin addInteger)
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_666
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_666]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_668
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_668]
                                                                    IUSD_POLICY]
                                                                    (delay
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_652
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_652]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_654
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_654]
                                                                    [(builtin bData)
                                                                    (con bytestring #69555344)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_654]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_652]])]))
                                                                    [f_headList
                                                                    lookup_lst_652]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair
                                                                    lookup_head_p_668]]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_666]])]))
                                                                    [f_headList
                                                                    lookup_lst_666]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]
                                                                    WS_AMOUNT_uw_964]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam ash_pc_699
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_699]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    ash_pc_699]]]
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
                                                                    WS_CUR_COLL_uw_958]
                                                                    [f_mkCons
                                                                    [(builtin iData)
                                                                    [(builtin subtractInteger)
                                                                    WS_CUR_DEBT_uw_960
                                                                    WS_AMOUNT_uw_964]]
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
                                                                    VAULT_CONTEXT]]]]]]]]]]]]]])]))]))]))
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
                                                                    WS_CUR_COLL_uw_958
                                                                    WS_CUR_PRICE_uw_962]
                                                                    (con integer 10000)]
                                                                    [(builtin multiplyInteger)
                                                                    [(builtin multiplyInteger)
                                                                    (con integer 13000)
                                                                    WS_CUR_DEBT_uw_960]
                                                                    (con integer 1000000)]]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [(builtin addInteger)
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_843
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_843]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_845
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_845]
                                                                    IUSD_POLICY]
                                                                    (delay
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_829
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_829]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_831
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_831]
                                                                    [(builtin bData)
                                                                    (con bytestring #69555344)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_831]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_829]])]))
                                                                    [f_headList
                                                                    lookup_lst_829]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair
                                                                    lookup_head_p_845]]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_843]])]))
                                                                    [f_headList
                                                                    lookup_lst_843]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]
                                                                    WS_CUR_DEBT_uw_960]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))]))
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
                                                                    [(lam ignore_957
                                                                    (force
                                                                    [f_ifThenElse
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsInteger)
                                                                    [(builtin addInteger)
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_936
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_936]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_938
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_938]
                                                                    IUSD_POLICY]
                                                                    (delay
                                                                    [Z
                                                                    (lam lookup_self
                                                                    (lam lookup_lst_922
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    lookup_lst_922]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_924
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_fstPair
                                                                    lookup_head_p_924]
                                                                    [(builtin bData)
                                                                    (con bytestring #69555344)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair
                                                                    lookup_head_p_924]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_922]])]))
                                                                    [f_headList
                                                                    lookup_lst_922]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair
                                                                    lookup_head_p_938]]])
                                                                    (delay
                                                                    [lookup_self
                                                                    [f_tailList
                                                                    lookup_lst_936]])]))
                                                                    [f_headList
                                                                    lookup_lst_936]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    [f_sndPair
                                                                    [(builtin unConstrData)
                                                                    VAULT_CONTEXT]]]]]]]]]
                                                                    WS_CUR_DEBT_uw_960]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [Z
                                                                    (lam self
                                                                    (lam sigs_864
                                                                    (lam pkh_865
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [f_nullList
                                                                    sigs_864]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse
                                                                    [(builtin equalsData)
                                                                    [f_headList
                                                                    sigs_864]
                                                                    pkh_865]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    [self
                                                                    [f_tailList
                                                                    sigs_864]
                                                                    pkh_865])]))]))))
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
                                                                    ri_dwd_1026]]]]]]]]])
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
                                                                    (con bytestring #feedfacefeedfacefeedfacefeedfacefeedfacefeedfacefeedface)]])
                                                                    [(builtin bData)
                                                                    (con bytestring #deaddeaddeaddeaddeaddeaddeaddeaddeaddeaddeaddeaddeaddead)]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList
                                                                    [f_tailList
                                                                    [f_tailList
                                                                    ri_to_flds_1011]]]])
                                                                    (delay
                                                                    [ri_self_1002
                                                                    [f_tailList
                                                                    ri_lst_1003]])]))
                                                               (delay
                                                                 [ri_self_1002
                                                                   [f_tailList
                                                                    ri_lst_1003]])]))
                                                          [f_headList
                                                            [f_sndPair
                                                              [(builtin unConstrData)
                                                                [f_headList
                                                                  ri_to_flds_1011]]]]])
                                                       [f_sndPair
                                                         [(builtin unConstrData)
                                                           [f_headList
                                                             [f_tailList
                                                               [f_sndPair
                                                                 [(builtin unConstrData)
                                                                   [f_headList
                                                                    ri_lst_1003]]]]]]]])])))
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
                                                        [f_tailList
                                                          v3_ctx_tail1]]]]]]]]]])
                                     [f_headList v3_ctx_tail1]])
                                  [f_tailList v3_ctx_fields]])
                               [f_headList v3_ctx_fields]])
                            [f_sndPair [(builtin unConstrData) ctx]]]))
                       (lam f
                         [(lam x [f (lam v [x x v])])
                           (lam x [f (lam v [x x v])])])])
                    (force (force (builtin sndPair)))])
                 (force (force (builtin fstPair)))])
              (force (builtin nullList))])
           (force (builtin tailList))])
        (force (builtin headList))])
     (force (builtin mkCons))])
  (force (builtin ifThenElse))])