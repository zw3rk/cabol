(program 1.1.0
[(lam f_ifThenElse_32322
   [(lam f_headList_32323
      [(lam f_tailList_32324
         [(lam f_nullList_32325
            [(lam f_fstPair_32326
               [(lam f_sndPair_32327
                  [(lam Z_32316
                     (lam ctx_0
                       (force
                         [f_ifThenElse_32322
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_31926 (con integer 0))
                               (lam choose_data_case_31925 (con integer 1))
                               (lam choose_data_case_31924 (con integer 2))
                               (lam choose_data_case_31923 (con integer 3))
                               (lam choose_data_case_31922 (con integer 4))
                               (lam choose_data_case_31921 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_31929
                                (force
                                  [f_ifThenElse_32322
                                    [(builtin equalsInteger)
                                      [f_fstPair_32326 v3_ctx_pair_31929]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_31932
                                         (force
                                           [f_ifThenElse_32322
                                             [f_nullList_32325
                                               v3_ctx_fields_31932]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_567_31934
                                                  [(lam POOL_TRANSACTION_31935
                                                     (force
                                                       [f_ifThenElse_32322
                                                         [f_nullList_32325
                                                           v3_shape_tail_567_31934]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_569_31937
                                                              [(lam POOL_REDEEMER_31938
                                                                 (force
                                                                   [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_569_31937]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_571_31940
                                                                    [(lam SCRIPT_INFO_31941
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_571_31940]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    POOL_TRANSACTION_31935
                                                                    (lam choose_data_case_31948
                                                                    (con integer 0))
                                                                    (lam choose_data_case_31947
                                                                    (con integer 1))
                                                                    (lam choose_data_case_31946
                                                                    (con integer 2))
                                                                    (lam choose_data_case_31945
                                                                    (con integer 3))
                                                                    (lam choose_data_case_31944
                                                                    (con integer 4))
                                                                    (lam choose_data_case_31943
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_31951
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_32326
                                                                    v3_txinfo_pair_31951]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_31954
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_txinfo_fields_31954]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_492_31956
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_492_31956]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_494_31958
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_494_31958]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_496_31960
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_496_31960]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_498_31962
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_498_31962]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_500_31964
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_500_31964]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_502_31966
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_502_31966]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_504_31968
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_504_31968]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_506_31970
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_506_31970]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_508_31972
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_508_31972]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_510_31974
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_510_31974]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_512_31976
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_512_31976]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_514_31978
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_514_31978]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_516_31980
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_516_31980]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_518_31982
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_518_31982]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_520_31984
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_520_31984]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_520_31984]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_31941
                                                                    (lam choose_data_case_31993
                                                                    (con integer 0))
                                                                    (lam choose_data_case_31992
                                                                    (con integer 1))
                                                                    (lam choose_data_case_31991
                                                                    (con integer 2))
                                                                    (lam choose_data_case_31990
                                                                    (con integer 3))
                                                                    (lam choose_data_case_31989
                                                                    (con integer 4))
                                                                    (lam choose_data_case_31988
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_31996
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_32326
                                                                    v3_si_pair_31996]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_31999
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_si_fields_31999]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_471_32001
                                                                    [(lam CURRENT_SPENDING_UTXO_32002
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_471_32001]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_473_32004
                                                                    [(lam v3_maybeDatum_32005
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_473_32004]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_32005
                                                                    (lam choose_data_case_32012
                                                                    (con integer 0))
                                                                    (lam choose_data_case_32011
                                                                    (con integer 1))
                                                                    (lam choose_data_case_32010
                                                                    (con integer 2))
                                                                    (lam choose_data_case_32009
                                                                    (con integer 3))
                                                                    (lam choose_data_case_32008
                                                                    (con integer 4))
                                                                    (lam choose_data_case_32007
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_32015
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_32326
                                                                    v3_md_pair_32015]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_32018
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_md_fields_32018]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_455_32020
                                                                    [(lam POOL_DATUM_32021
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    v3_shape_tail_455_32020]
                                                                    (delay
                                                                    [(lam WS_IN_A_32094
                                                                    [(lam WS_IN_B_32166
                                                                    [(lam link_fields_cached_pool_datum_212_32169
                                                                    [(lam link_fields_cached_pool_redeemer_217_32172
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsInteger)
                                                                    WS_IN_A_32094
                                                                    [(builtin subtractInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_32323
                                                                    link_fields_cached_pool_redeemer_217_32172]]
                                                                    [(builtin unIData)
                                                                    [f_headList_32323
                                                                    link_fields_cached_pool_datum_212_32169]]]]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsInteger)
                                                                    WS_IN_B_32166
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin multiplyInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_32323
                                                                    link_fields_cached_pool_redeemer_217_32172]]
                                                                    [(builtin unIData)
                                                                    [f_headList_32323
                                                                    [f_tailList_32324
                                                                    link_fields_cached_pool_redeemer_217_32172]]]]
                                                                    [(builtin multiplyInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_32323
                                                                    link_fields_cached_pool_datum_212_32169]]
                                                                    [(builtin unIData)
                                                                    [f_headList_32323
                                                                    [f_tailList_32324
                                                                    link_fields_cached_pool_datum_212_32169]]]]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam voa_cached_toflds_275_32189
                                                                    [(lam voa_cached_outer_294_32193
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsInteger)
                                                                    [Z_32316
                                                                    (lam lookup_self_328_32194
                                                                    (lam lookup_lst_329_32195
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    lookup_lst_329_32195]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_331_32197
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_32326
                                                                    lookup_head_p_331_32197]
                                                                    [(builtin bData)
                                                                    (con bytestring #41414141414141414141414141414141414141414141414141414141)]]
                                                                    (delay
                                                                    [Z_32316
                                                                    (lam lookup_self_313_32204
                                                                    (lam lookup_lst_314_32205
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    lookup_lst_314_32205]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_316_32207
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_32326
                                                                    lookup_head_p_316_32207]
                                                                    [(builtin bData)
                                                                    (con bytestring #5441)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_32327
                                                                    lookup_head_p_316_32207]])
                                                                    (delay
                                                                    [lookup_self_313_32204
                                                                    [f_tailList_32324
                                                                    lookup_lst_314_32205]])]))
                                                                    [f_headList_32323
                                                                    lookup_lst_314_32205]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_32327
                                                                    lookup_head_p_331_32197]]])
                                                                    (delay
                                                                    [lookup_self_328_32194
                                                                    [f_tailList_32324
                                                                    lookup_lst_329_32195]])]))
                                                                    [f_headList_32323
                                                                    lookup_lst_329_32195]])])))
                                                                    voa_cached_outer_294_32193]
                                                                    [(builtin unIData)
                                                                    [f_headList_32323
                                                                    link_fields_cached_pool_redeemer_217_32172]]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsInteger)
                                                                    [Z_32316
                                                                    (lam lookup_self_375_32227
                                                                    (lam lookup_lst_376_32228
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    lookup_lst_376_32228]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_378_32230
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_32326
                                                                    lookup_head_p_378_32230]
                                                                    [(builtin bData)
                                                                    (con bytestring #42424242424242424242424242424242424242424242424242424242)]]
                                                                    (delay
                                                                    [Z_32316
                                                                    (lam lookup_self_360_32237
                                                                    (lam lookup_lst_361_32238
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    lookup_lst_361_32238]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_363_32240
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_32326
                                                                    lookup_head_p_363_32240]
                                                                    [(builtin bData)
                                                                    (con bytestring #5442)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_32327
                                                                    lookup_head_p_363_32240]])
                                                                    (delay
                                                                    [lookup_self_360_32237
                                                                    [f_tailList_32324
                                                                    lookup_lst_361_32238]])]))
                                                                    [f_headList_32323
                                                                    lookup_lst_361_32238]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_32327
                                                                    lookup_head_p_378_32230]]])
                                                                    (delay
                                                                    [lookup_self_375_32227
                                                                    [f_tailList_32324
                                                                    lookup_lst_376_32228]])]))
                                                                    [f_headList_32323
                                                                    lookup_lst_376_32228]])])))
                                                                    voa_cached_outer_294_32193]
                                                                    [(builtin unIData)
                                                                    [f_headList_32323
                                                                    [f_tailList_32324
                                                                    link_fields_cached_pool_redeemer_217_32172]]]]
                                                                    (delay
                                                                    [(lam ash_pc_pair_404_32264
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_32326
                                                                    ash_pc_pair_404_32264]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsData)
                                                                    [f_headList_32323
                                                                    [f_sndPair_32327
                                                                    ash_pc_pair_404_32264]]
                                                                    [(builtin bData)
                                                                    (con bytestring #abababababababababababababababababababababababababababab)]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsData)
                                                                    [f_headList_32323
                                                                    [f_sndPair_32327
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32323
                                                                    [f_tailList_32324
                                                                    [f_tailList_32324
                                                                    voa_cached_toflds_275_32189]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [f_headList_32323
                                                                    link_fields_cached_pool_redeemer_217_32172]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [f_headList_32323
                                                                    [f_tailList_32324
                                                                    link_fields_cached_pool_redeemer_217_32172]]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32323
                                                                    [f_sndPair_32327
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32323
                                                                    voa_cached_toflds_275_32189]]]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unMapData)
                                                                    [f_headList_32323
                                                                    [f_tailList_32324
                                                                    voa_cached_toflds_275_32189]]]])
                                                                    [f_sndPair_32327
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32323
                                                                    [(builtin unListData)
                                                                    [f_headList_32323
                                                                    [f_tailList_32324
                                                                    [f_tailList_32324
                                                                    v3_txinfo_fields_31954]]]]]]]])]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_sndPair_32327
                                                                    [(builtin unConstrData)
                                                                    POOL_REDEEMER_31938]]])
                                                                    [f_sndPair_32327
                                                                    [(builtin unConstrData)
                                                                    POOL_DATUM_32021]]])
                                                                    [Z_32316
                                                                    (lam siv_self_114_32101
                                                                    (lam siv_lst_115_32102
                                                                    (lam siv_acc_116_32103
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    siv_lst_115_32102]
                                                                    (delay
                                                                    siv_acc_116_32103)
                                                                    (delay
                                                                    [(lam siv_toflds_124_32111
                                                                    [(lam siv_cpair_128_32116
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_32326
                                                                    siv_cpair_128_32116]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsData)
                                                                    [f_headList_32323
                                                                    [f_sndPair_32327
                                                                    siv_cpair_128_32116]]
                                                                    [(builtin bData)
                                                                    (con bytestring #fefefefefefefefefefefefefefefefefefefefefefefefefefefefe)]]
                                                                    (delay
                                                                    [siv_self_114_32101
                                                                    [f_tailList_32324
                                                                    siv_lst_115_32102]
                                                                    [(builtin addInteger)
                                                                    siv_acc_116_32103
                                                                    [Z_32316
                                                                    (lam lookup_self_168_32127
                                                                    (lam lookup_lst_169_32128
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    lookup_lst_169_32128]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_171_32130
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_32326
                                                                    lookup_head_p_171_32130]
                                                                    [(builtin bData)
                                                                    (con bytestring #42424242424242424242424242424242424242424242424242424242)]]
                                                                    (delay
                                                                    [Z_32316
                                                                    (lam lookup_self_153_32136
                                                                    (lam lookup_lst_154_32137
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    lookup_lst_154_32137]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_156_32139
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_32326
                                                                    lookup_head_p_156_32139]
                                                                    [(builtin bData)
                                                                    (con bytestring #5442)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_32327
                                                                    lookup_head_p_156_32139]])
                                                                    (delay
                                                                    [lookup_self_153_32136
                                                                    [f_tailList_32324
                                                                    lookup_lst_154_32137]])]))
                                                                    [f_headList_32323
                                                                    lookup_lst_154_32137]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_32327
                                                                    lookup_head_p_171_32130]]])
                                                                    (delay
                                                                    [lookup_self_168_32127
                                                                    [f_tailList_32324
                                                                    lookup_lst_169_32128]])]))
                                                                    [f_headList_32323
                                                                    lookup_lst_169_32128]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList_32323
                                                                    [f_tailList_32324
                                                                    siv_toflds_124_32111]]]]]])
                                                                    (delay
                                                                    [siv_self_114_32101
                                                                    [f_tailList_32324
                                                                    siv_lst_115_32102]
                                                                    siv_acc_116_32103])]))
                                                                    (delay
                                                                    [siv_self_114_32101
                                                                    [f_tailList_32324
                                                                    siv_lst_115_32102]
                                                                    siv_acc_116_32103])]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32323
                                                                    [f_sndPair_32327
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32323
                                                                    siv_toflds_124_32111]]]]]])
                                                                    [f_sndPair_32327
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32323
                                                                    [f_tailList_32324
                                                                    [f_sndPair_32327
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32323
                                                                    siv_lst_115_32102]]]]]]]])]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_32323
                                                                    v3_txinfo_fields_31954]]
                                                                    (con integer 0)]])
                                                                    [Z_32316
                                                                    (lam siv_self_9_32029
                                                                    (lam siv_lst_10_32030
                                                                    (lam siv_acc_11_32031
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    siv_lst_10_32030]
                                                                    (delay
                                                                    siv_acc_11_32031)
                                                                    (delay
                                                                    [(lam siv_toflds_19_32039
                                                                    [(lam siv_cpair_23_32044
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_32326
                                                                    siv_cpair_23_32044]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsData)
                                                                    [f_headList_32323
                                                                    [f_sndPair_32327
                                                                    siv_cpair_23_32044]]
                                                                    [(builtin bData)
                                                                    (con bytestring #fefefefefefefefefefefefefefefefefefefefefefefefefefefefe)]]
                                                                    (delay
                                                                    [siv_self_9_32029
                                                                    [f_tailList_32324
                                                                    siv_lst_10_32030]
                                                                    [(builtin addInteger)
                                                                    siv_acc_11_32031
                                                                    [Z_32316
                                                                    (lam lookup_self_63_32055
                                                                    (lam lookup_lst_64_32056
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    lookup_lst_64_32056]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_66_32058
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_32326
                                                                    lookup_head_p_66_32058]
                                                                    [(builtin bData)
                                                                    (con bytestring #41414141414141414141414141414141414141414141414141414141)]]
                                                                    (delay
                                                                    [Z_32316
                                                                    (lam lookup_self_48_32064
                                                                    (lam lookup_lst_49_32065
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [f_nullList_32325
                                                                    lookup_lst_49_32065]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_51_32067
                                                                    (force
                                                                    [f_ifThenElse_32322
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_32326
                                                                    lookup_head_p_51_32067]
                                                                    [(builtin bData)
                                                                    (con bytestring #5441)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_32327
                                                                    lookup_head_p_51_32067]])
                                                                    (delay
                                                                    [lookup_self_48_32064
                                                                    [f_tailList_32324
                                                                    lookup_lst_49_32065]])]))
                                                                    [f_headList_32323
                                                                    lookup_lst_49_32065]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_32327
                                                                    lookup_head_p_66_32058]]])
                                                                    (delay
                                                                    [lookup_self_63_32055
                                                                    [f_tailList_32324
                                                                    lookup_lst_64_32056]])]))
                                                                    [f_headList_32323
                                                                    lookup_lst_64_32056]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList_32323
                                                                    [f_tailList_32324
                                                                    siv_toflds_19_32039]]]]]])
                                                                    (delay
                                                                    [siv_self_9_32029
                                                                    [f_tailList_32324
                                                                    siv_lst_10_32030]
                                                                    siv_acc_11_32031])]))
                                                                    (delay
                                                                    [siv_self_9_32029
                                                                    [f_tailList_32324
                                                                    siv_lst_10_32030]
                                                                    siv_acc_11_32031])]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32323
                                                                    [f_sndPair_32327
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32323
                                                                    siv_toflds_19_32039]]]]]])
                                                                    [f_sndPair_32327
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32323
                                                                    [f_tailList_32324
                                                                    [f_sndPair_32327
                                                                    [(builtin unConstrData)
                                                                    [f_headList_32323
                                                                    siv_lst_10_32030]]]]]]]])]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_32323
                                                                    v3_txinfo_fields_31954]]
                                                                    (con integer 0)]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_32323
                                                                    v3_md_fields_32018]])
                                                                    [f_tailList_32324
                                                                    v3_md_fields_32018]])]))
                                                                    [f_sndPair_32327
                                                                    v3_md_pair_32015]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_32005]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_32323
                                                                    v3_shape_tail_471_32001]])
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_471_32001]])]))
                                                                    [f_headList_32323
                                                                    v3_si_fields_31999]])
                                                                    [f_tailList_32324
                                                                    v3_si_fields_31999]])]))
                                                                    [f_sndPair_32327
                                                                    v3_si_pair_31996]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_31941]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_518_31982]])]))
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_516_31980]])]))
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_514_31978]])]))
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_512_31976]])]))
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_510_31974]])]))
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_508_31972]])]))
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_506_31970]])]))
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_504_31968]])]))
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_502_31966]])]))
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_500_31964]])]))
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_498_31962]])]))
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_496_31960]])]))
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_494_31958]])]))
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_492_31956]])]))
                                                                    [f_tailList_32324
                                                                    v3_txinfo_fields_31954]])]))
                                                                    [f_sndPair_32327
                                                                    v3_txinfo_pair_31951]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    POOL_TRANSACTION_31935]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_32323
                                                                    v3_shape_tail_569_31937]])
                                                                    [f_tailList_32324
                                                                    v3_shape_tail_569_31937]])]))
                                                                [f_headList_32323
                                                                  v3_shape_tail_567_31934]])
                                                             [f_tailList_32324
                                                               v3_shape_tail_567_31934]])]))
                                                    [f_headList_32323
                                                      v3_ctx_fields_31932]])
                                                 [f_tailList_32324
                                                   v3_ctx_fields_31932]])]))
                                        [f_sndPair_32327 v3_ctx_pair_31929]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_32317
                      [(lam x_32318
                         [f_32317 (lam v_32319 [x_32318 x_32318 v_32319])])
                        (lam x_32320
                          [f_32317 (lam v_32321 [x_32320 x_32320 v_32321])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])