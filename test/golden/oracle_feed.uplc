(program 1.1.0
[(lam f_ifThenElse_10814
   [(lam f_headList_10815
      [(lam f_tailList_10816
         [(lam f_nullList_10817
            [(lam f_fstPair_10818
               [(lam f_sndPair_10819
                  (lam ctx_0
                    (force
                      [f_ifThenElse_10814
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_10641 (con integer 0))
                            (lam choose_data_case_10640 (con integer 1))
                            (lam choose_data_case_10639 (con integer 2))
                            (lam choose_data_case_10638 (con integer 3))
                            (lam choose_data_case_10637 (con integer 4))
                            (lam choose_data_case_10636 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_10644
                             (force
                               [f_ifThenElse_10814
                                 [(builtin equalsInteger)
                                   [f_fstPair_10818 v3_ctx_pair_10644]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_10647
                                      (force
                                        [f_ifThenElse_10814
                                          [f_nullList_10817
                                            v3_ctx_fields_10647]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_264_10649
                                               [(lam FEED_TRANSACTION_10650
                                                  (force
                                                    [f_ifThenElse_10814
                                                      [f_nullList_10817
                                                        v3_shape_tail_264_10649]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_266_10652
                                                           [(lam UPDATE_REDEEMER_10653
                                                              (force
                                                                [f_ifThenElse_10814
                                                                  [f_nullList_10817
                                                                    v3_shape_tail_266_10652]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_268_10655
                                                                    [(lam SCRIPT_INFO_10656
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_268_10655]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    FEED_TRANSACTION_10650
                                                                    (lam choose_data_case_10663
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10662
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10661
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10660
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10659
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10658
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_10666
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_10818
                                                                    v3_txinfo_pair_10666]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_10669
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_txinfo_fields_10669]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_189_10671
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_189_10671]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_191_10673
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_191_10673]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_193_10675
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_193_10675]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_195_10677
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_195_10677]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_197_10679
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_197_10679]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_199_10681
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_199_10681]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_201_10683
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_201_10683]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_203_10685
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_203_10685]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_205_10687
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_205_10687]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_207_10689
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_207_10689]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_209_10691
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_209_10691]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_211_10693
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_211_10693]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_213_10695
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_213_10695]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_215_10697
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_215_10697]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_217_10699
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_217_10699]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_217_10699]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_10656
                                                                    (lam choose_data_case_10708
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10707
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10706
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10705
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10704
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10703
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_10711
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_10818
                                                                    v3_si_pair_10711]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_10714
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_si_fields_10714]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_168_10716
                                                                    [(lam CURRENT_SPENDING_UTXO_10717
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_168_10716]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_170_10719
                                                                    [(lam v3_maybeDatum_10720
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_170_10719]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_10720
                                                                    (lam choose_data_case_10727
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10726
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10725
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10724
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10723
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10722
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_10730
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_10818
                                                                    v3_md_pair_10730]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_10733
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_md_fields_10733]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_152_10735
                                                                    [(lam FEED_DATUM_10736
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [f_nullList_10817
                                                                    v3_shape_tail_152_10735]
                                                                    (delay
                                                                    [(lam link_fields_cached_feed_datum_1_10740
                                                                    [(lam link_fields_cached_update_redeemer_6_10743
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_10815
                                                                    link_fields_cached_update_redeemer_6_10743]]
                                                                    [(builtin addInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_10815
                                                                    link_fields_cached_feed_datum_1_10740]]
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    [(lam WS_NEW_RID_uw_29_10745
                                                                    [(lam WS_NEW_PRICE_uw_35_10748
                                                                    [(lam WS_NEW_PUB_uw_43_10752
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [(builtin verifyEd25519Signature)
                                                                    (con bytestring #4142434445464748494a4b4c4d4e4f505152535455565758595a303132333435)
                                                                    [(builtin sha2_256)
                                                                    [(builtin appendByteString)
                                                                    [(builtin appendByteString)
                                                                    [(builtin integerToByteString)
                                                                    (con bool True)
                                                                    (con integer 8)
                                                                    WS_NEW_RID_uw_29_10745]
                                                                    [(builtin integerToByteString)
                                                                    (con bool True)
                                                                    (con integer 8)
                                                                    WS_NEW_PRICE_uw_35_10748]]
                                                                    [(builtin integerToByteString)
                                                                    (con bool True)
                                                                    (con integer 8)
                                                                    WS_NEW_PUB_uw_43_10752]]]
                                                                    [(builtin unBData)
                                                                    [f_headList_10815
                                                                    [f_tailList_10816
                                                                    [f_tailList_10816
                                                                    [f_tailList_10816
                                                                    link_fields_cached_update_redeemer_6_10743]]]]]]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam voa_cached_toflds_76_10777
                                                                    [(lam ash_pc_pair_101_10782
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_10818
                                                                    ash_pc_pair_101_10782]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [(builtin equalsData)
                                                                    [f_headList_10815
                                                                    [f_sndPair_10819
                                                                    ash_pc_pair_101_10782]]
                                                                    [(builtin bData)
                                                                    (con bytestring #cdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcdcd)]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10814
                                                                    [(builtin equalsData)
                                                                    [f_headList_10815
                                                                    [f_sndPair_10819
                                                                    [(builtin unConstrData)
                                                                    [f_headList_10815
                                                                    [f_tailList_10816
                                                                    [f_tailList_10816
                                                                    voa_cached_toflds_76_10777]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_NEW_RID_uw_29_10745]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_NEW_PRICE_uw_35_10748]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    WS_NEW_PUB_uw_43_10752]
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
                                                                    [f_headList_10815
                                                                    [f_sndPair_10819
                                                                    [(builtin unConstrData)
                                                                    [f_headList_10815
                                                                    voa_cached_toflds_76_10777]]]]]])
                                                                    [f_sndPair_10819
                                                                    [(builtin unConstrData)
                                                                    [f_headList_10815
                                                                    [(builtin unListData)
                                                                    [f_headList_10815
                                                                    [f_tailList_10816
                                                                    [f_tailList_10816
                                                                    v3_txinfo_fields_10669]]]]]]]])]))
                                                                    [(builtin unIData)
                                                                    [f_headList_10815
                                                                    [f_tailList_10816
                                                                    [f_tailList_10816
                                                                    link_fields_cached_update_redeemer_6_10743]]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_10815
                                                                    [f_tailList_10816
                                                                    link_fields_cached_update_redeemer_6_10743]]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_10815
                                                                    link_fields_cached_update_redeemer_6_10743]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_sndPair_10819
                                                                    [(builtin unConstrData)
                                                                    UPDATE_REDEEMER_10653]]])
                                                                    [f_sndPair_10819
                                                                    [(builtin unConstrData)
                                                                    FEED_DATUM_10736]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_10815
                                                                    v3_md_fields_10733]])
                                                                    [f_tailList_10816
                                                                    v3_md_fields_10733]])]))
                                                                    [f_sndPair_10819
                                                                    v3_md_pair_10730]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_10720]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_10815
                                                                    v3_shape_tail_168_10716]])
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_168_10716]])]))
                                                                    [f_headList_10815
                                                                    v3_si_fields_10714]])
                                                                    [f_tailList_10816
                                                                    v3_si_fields_10714]])]))
                                                                    [f_sndPair_10819
                                                                    v3_si_pair_10711]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_10656]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_215_10697]])]))
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_213_10695]])]))
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_211_10693]])]))
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_209_10691]])]))
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_207_10689]])]))
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_205_10687]])]))
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_203_10685]])]))
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_201_10683]])]))
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_199_10681]])]))
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_197_10679]])]))
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_195_10677]])]))
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_193_10675]])]))
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_191_10673]])]))
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_189_10671]])]))
                                                                    [f_tailList_10816
                                                                    v3_txinfo_fields_10669]])]))
                                                                    [f_sndPair_10819
                                                                    v3_txinfo_pair_10666]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    FEED_TRANSACTION_10650]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_10815
                                                                    v3_shape_tail_266_10652]])
                                                                    [f_tailList_10816
                                                                    v3_shape_tail_266_10652]])]))
                                                             [f_headList_10815
                                                               v3_shape_tail_264_10649]])
                                                          [f_tailList_10816
                                                            v3_shape_tail_264_10649]])]))
                                                 [f_headList_10815
                                                   v3_ctx_fields_10647]])
                                              [f_tailList_10816
                                                v3_ctx_fields_10647]])]))
                                     [f_sndPair_10819 v3_ctx_pair_10644]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])