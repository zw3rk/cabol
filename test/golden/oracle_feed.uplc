(program 1.1.0
[(lam f_ifThenElse_10999
   [(lam f_headList_11000
      [(lam f_tailList_11001
         [(lam f_nullList_11002
            [(lam f_fstPair_11003
               [(lam f_sndPair_11004
                  (lam ctx_0
                    (force
                      [f_ifThenElse_10999
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_10824 (con integer 0))
                            (lam choose_data_case_10823 (con integer 1))
                            (lam choose_data_case_10822 (con integer 2))
                            (lam choose_data_case_10821 (con integer 3))
                            (lam choose_data_case_10820 (con integer 4))
                            (lam choose_data_case_10819 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_10827
                             (force
                               [f_ifThenElse_10999
                                 [(builtin equalsInteger)
                                   [f_fstPair_11003 v3_ctx_pair_10827]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_10830
                                      (force
                                        [f_ifThenElse_10999
                                          [f_nullList_11002
                                            v3_ctx_fields_10830]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_264_10832
                                               [(lam FEED_TRANSACTION_10833
                                                  (force
                                                    [f_ifThenElse_10999
                                                      [f_nullList_11002
                                                        v3_shape_tail_264_10832]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_266_10835
                                                           [(lam UPDATE_REDEEMER_10836
                                                              (force
                                                                [f_ifThenElse_10999
                                                                  [f_nullList_11002
                                                                    v3_shape_tail_266_10835]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_268_10838
                                                                    [(lam SCRIPT_INFO_10839
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_268_10838]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    FEED_TRANSACTION_10833
                                                                    (lam choose_data_case_10846
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10845
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10844
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10843
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10842
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10841
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_10849
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_11003
                                                                    v3_txinfo_pair_10849]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_10852
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_txinfo_fields_10852]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_189_10854
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_189_10854]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_191_10856
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_191_10856]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_193_10858
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_193_10858]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_195_10860
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_195_10860]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_197_10862
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_197_10862]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_199_10864
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_199_10864]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_201_10866
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_201_10866]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_203_10868
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_203_10868]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_205_10870
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_205_10870]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_207_10872
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_207_10872]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_209_10874
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_209_10874]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_211_10876
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_211_10876]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_213_10878
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_213_10878]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_215_10880
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_215_10880]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_217_10882
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_217_10882]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_217_10882]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_10839
                                                                    (lam choose_data_case_10891
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10890
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10889
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10888
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10887
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10886
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_10894
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_11003
                                                                    v3_si_pair_10894]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_10897
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_si_fields_10897]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_168_10899
                                                                    [(lam CURRENT_SPENDING_UTXO_10900
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_168_10899]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_170_10902
                                                                    [(lam v3_maybeDatum_10903
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_170_10902]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_10903
                                                                    (lam choose_data_case_10910
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10909
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10908
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10907
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10906
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10905
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_10913
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_11003
                                                                    v3_md_pair_10913]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_10916
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_md_fields_10916]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_152_10918
                                                                    [(lam FEED_DATUM_10919
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [f_nullList_11002
                                                                    v3_shape_tail_152_10918]
                                                                    (delay
                                                                    [(lam link_fields_cached_feed_datum_1_10923
                                                                    [(lam link_fields_cached_update_redeemer_6_10926
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_11000
                                                                    link_fields_cached_update_redeemer_6_10926]]
                                                                    [(builtin addInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_11000
                                                                    link_fields_cached_feed_datum_1_10923]]
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    [(lam WS_NEW_RID_uw_29_10928
                                                                    [(lam WS_NEW_PRICE_uw_35_10931
                                                                    [(lam WS_NEW_PUB_uw_43_10935
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [(builtin verifyEd25519Signature)
                                                                    (con bytestring #4142434445464748494a4b4c4d4e4f505152535455565758595a303132333435)
                                                                    [(builtin sha2_256)
                                                                    [(builtin appendByteString)
                                                                    [(builtin appendByteString)
                                                                    [(builtin integerToByteString)
                                                                    (con bool True)
                                                                    (con integer 8)
                                                                    WS_NEW_RID_uw_29_10928]
                                                                    [(builtin integerToByteString)
                                                                    (con bool True)
                                                                    (con integer 8)
                                                                    WS_NEW_PRICE_uw_35_10931]]
                                                                    [(builtin integerToByteString)
                                                                    (con bool True)
                                                                    (con integer 8)
                                                                    WS_NEW_PUB_uw_43_10935]]]
                                                                    [(builtin unBData)
                                                                    [f_headList_11000
                                                                    [f_tailList_11001
                                                                    [f_tailList_11001
                                                                    [f_tailList_11001
                                                                    link_fields_cached_update_redeemer_6_10926]]]]]]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam voa_cached_toflds_76_10962
                                                                    [(lam ash_pc_pair_101_10967
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_11003
                                                                    ash_pc_pair_101_10967]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [(builtin equalsData)
                                                                    [f_headList_11000
                                                                    [f_sndPair_11004
                                                                    ash_pc_pair_101_10967]]
                                                                    [(builtin bData)
                                                                    (con bytestring #cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd)]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10999
                                                                    [(builtin equalsData)
                                                                    [f_headList_11000
                                                                    [f_sndPair_11004
                                                                    [(builtin unConstrData)
                                                                    [f_headList_11000
                                                                    [f_tailList_11001
                                                                    [f_tailList_11001
                                                                    voa_cached_toflds_76_10962]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_NEW_RID_uw_29_10928]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_NEW_PRICE_uw_35_10931]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_NEW_PUB_uw_43_10935]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_11000
                                                                    [f_sndPair_11004
                                                                    [(builtin unConstrData)
                                                                    [f_headList_11000
                                                                    voa_cached_toflds_76_10962]]]]]])
                                                                    [f_sndPair_11004
                                                                    [(builtin unConstrData)
                                                                    [f_headList_11000
                                                                    [(builtin unListData)
                                                                    [f_headList_11000
                                                                    [f_tailList_11001
                                                                    [f_tailList_11001
                                                                    [f_sndPair_11004
                                                                    [(builtin unConstrData)
                                                                    FEED_TRANSACTION_10833]]]]]]]]]])]))
                                                                    [(builtin unIData)
                                                                    [f_headList_11000
                                                                    [f_tailList_11001
                                                                    [f_tailList_11001
                                                                    link_fields_cached_update_redeemer_6_10926]]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_11000
                                                                    [f_tailList_11001
                                                                    link_fields_cached_update_redeemer_6_10926]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_11000
                                                                    link_fields_cached_update_redeemer_6_10926]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_sndPair_11004
                                                                    [(builtin unConstrData)
                                                                    UPDATE_REDEEMER_10836]]])
                                                                    [f_sndPair_11004
                                                                    [(builtin unConstrData)
                                                                    FEED_DATUM_10919]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_11000
                                                                    v3_md_fields_10916]])
                                                                    [f_tailList_11001
                                                                    v3_md_fields_10916]])]))
                                                                    [f_sndPair_11004
                                                                    v3_md_pair_10913]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_10903]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_11000
                                                                    v3_shape_tail_168_10899]])
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_168_10899]])]))
                                                                    [f_headList_11000
                                                                    v3_si_fields_10897]])
                                                                    [f_tailList_11001
                                                                    v3_si_fields_10897]])]))
                                                                    [f_sndPair_11004
                                                                    v3_si_pair_10894]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_10839]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_215_10880]])]))
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_213_10878]])]))
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_211_10876]])]))
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_209_10874]])]))
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_207_10872]])]))
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_205_10870]])]))
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_203_10868]])]))
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_201_10866]])]))
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_199_10864]])]))
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_197_10862]])]))
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_195_10860]])]))
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_193_10858]])]))
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_191_10856]])]))
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_189_10854]])]))
                                                                    [f_tailList_11001
                                                                    v3_txinfo_fields_10852]])]))
                                                                    [f_sndPair_11004
                                                                    v3_txinfo_pair_10849]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    FEED_TRANSACTION_10833]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_11000
                                                                    v3_shape_tail_266_10835]])
                                                                    [f_tailList_11001
                                                                    v3_shape_tail_266_10835]])]))
                                                             [f_headList_11000
                                                               v3_shape_tail_264_10832]])
                                                          [f_tailList_11001
                                                            v3_shape_tail_264_10832]])]))
                                                 [f_headList_11000
                                                   v3_ctx_fields_10830]])
                                              [f_tailList_11001
                                                v3_ctx_fields_10830]])]))
                                     [f_sndPair_11004 v3_ctx_pair_10827]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])