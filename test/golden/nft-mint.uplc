(program 1.1.0
[(lam f_ifThenElse_10818
   [(lam f_headList_10819
      [(lam f_tailList_10820
         [(lam f_nullList_10821
            [(lam f_fstPair_10822
               [(lam f_sndPair_10823
                  [(lam Z_10812
                     (lam ctx_0
                       (force
                         [f_ifThenElse_10818
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_10645 (con integer 0))
                               (lam choose_data_case_10644 (con integer 1))
                               (lam choose_data_case_10643 (con integer 2))
                               (lam choose_data_case_10642 (con integer 3))
                               (lam choose_data_case_10641 (con integer 4))
                               (lam choose_data_case_10640 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_10648
                                (force
                                  [f_ifThenElse_10818
                                    [(builtin equalsInteger)
                                      [f_fstPair_10822 v3_ctx_pair_10648]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_10651
                                         (force
                                           [f_ifThenElse_10818
                                             [f_nullList_10821
                                               v3_ctx_fields_10651]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_212_10653
                                                  [(lam NFT_TRANSACTION_10654
                                                     (force
                                                       [f_ifThenElse_10818
                                                         [f_nullList_10821
                                                           v3_shape_tail_212_10653]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_214_10656
                                                              [(lam MINT_REDEEMER_10657
                                                                 (force
                                                                   [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_214_10656]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_216_10659
                                                                    [(lam v3_scriptInfo_10660
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_216_10659]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    NFT_TRANSACTION_10654
                                                                    (lam choose_data_case_10667
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10666
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10665
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10664
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10663
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10662
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_10670
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_10822
                                                                    v3_txinfo_pair_10670]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_10673
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_txinfo_fields_10673]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_137_10675
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_137_10675]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_139_10677
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_139_10677]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_141_10679
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_141_10679]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_143_10681
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_143_10681]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_145_10683
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_145_10683]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_147_10685
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_147_10685]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_149_10687
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_149_10687]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_151_10689
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_151_10689]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_153_10691
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_153_10691]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_155_10693
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_155_10693]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_157_10695
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_157_10695]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_159_10697
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_159_10697]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_161_10699
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_161_10699]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_163_10701
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_163_10701]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_165_10703
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_165_10703]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_165_10703]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_scriptInfo_10660
                                                                    (lam choose_data_case_10712
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10711
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10710
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10709
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10708
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10707
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_mint_pair_10715
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_10822
                                                                    v3_mint_pair_10715]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_mint_fields_10718
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_mint_fields_10718]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_121_10720
                                                                    [(lam v3_mint_currency_data_10721
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    v3_shape_tail_121_10720]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_mint_currency_data_10721
                                                                    (lam choose_data_case_10728
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10727
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10726
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10725
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10724
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10723
                                                                    (con integer 5))]
                                                                    (con integer 4)]
                                                                    (delay
                                                                    [(lam v3_mint_currency_bytes_10731
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [(builtin equalsData)
                                                                    v3_mint_currency_data_10721
                                                                    [(builtin bData)
                                                                    v3_mint_currency_bytes_10731]]
                                                                    (delay
                                                                    [(lam link_fields_cached_nft_transaction_1_10736
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [(builtin equalsInteger)
                                                                    [Z_10812
                                                                    (lam self_25_10737
                                                                    (lam lst_7_10738
                                                                    (lam acc_8_10739
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    lst_7_10738]
                                                                    (delay
                                                                    acc_8_10739)
                                                                    (delay
                                                                    [(lam ii_ref_21_10744
                                                                    [(lam tail_17_10746
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [(builtin equalsData)
                                                                    ii_ref_21_10744
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin bData)
                                                                    (con bytestring #b4a3c2d1e5f6789012345678901234567890123456789012345678901234)]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    (con integer 0)]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]
                                                                    (delay
                                                                    [self_25_10737
                                                                    tail_17_10746
                                                                    [(builtin addInteger)
                                                                    acc_8_10739
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self_25_10737
                                                                    tail_17_10746
                                                                    acc_8_10739])]))
                                                                    [f_tailList_10820
                                                                    lst_7_10738]])
                                                                    [f_headList_10819
                                                                    [f_sndPair_10823
                                                                    [(builtin unConstrData)
                                                                    [f_headList_10819
                                                                    lst_7_10738]]]]])]))))
                                                                    [(builtin unListData)
                                                                    [f_headList_10819
                                                                    [f_sndPair_10823
                                                                    [(builtin unConstrData)
                                                                    NFT_TRANSACTION_10654]]]]
                                                                    (con integer 0)]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [(builtin equalsInteger)
                                                                    [Z_10812
                                                                    (lam self_10767
                                                                    (lam entries_41_10768
                                                                    (lam acc_42_10769
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    entries_41_10768]
                                                                    (delay
                                                                    acc_42_10769)
                                                                    (delay
                                                                    [(lam entry_45_10771
                                                                    [(lam rest_49_10773
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_10822
                                                                    entry_45_10771]
                                                                    [(builtin bData)
                                                                    v3_mint_currency_bytes_10731]]
                                                                    (delay
                                                                    [self_10767
                                                                    rest_49_10773
                                                                    [Z_10812
                                                                    (lam inner_self_10777
                                                                    (lam ilist_58_10778
                                                                    (lam iacc_59_10779
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [f_nullList_10821
                                                                    ilist_58_10778]
                                                                    (delay
                                                                    iacc_59_10779)
                                                                    (delay
                                                                    [inner_self_10777
                                                                    [f_tailList_10820
                                                                    ilist_58_10778]
                                                                    [(builtin addInteger)
                                                                    iacc_59_10779
                                                                    (con integer 1)]])]))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_10823
                                                                    entry_45_10771]]
                                                                    acc_42_10769]])
                                                                    (delay
                                                                    [self_10767
                                                                    rest_49_10773
                                                                    acc_42_10769])]))
                                                                    [f_tailList_10820
                                                                    entries_41_10768]])
                                                                    [f_headList_10819
                                                                    entries_41_10768]])]))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_10819
                                                                    [f_tailList_10820
                                                                    [f_tailList_10820
                                                                    [f_tailList_10820
                                                                    [f_tailList_10820
                                                                    [f_sndPair_10823
                                                                    [(builtin unConstrData)
                                                                    NFT_TRANSACTION_10654]]]]]]]]
                                                                    (con integer 0)]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10818
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_sndPair_10823
                                                                    [f_headList_10819
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_10823
                                                                    [f_headList_10819
                                                                    [(builtin unMapData)
                                                                    [f_headList_10819
                                                                    [f_tailList_10820
                                                                    [f_tailList_10820
                                                                    [f_tailList_10820
                                                                    [f_tailList_10820
                                                                    link_fields_cached_nft_transaction_1_10736]]]]]]]]]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_sndPair_10823
                                                                    [(builtin unConstrData)
                                                                    NFT_TRANSACTION_10654]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unBData)
                                                                    v3_mint_currency_data_10721]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_10819
                                                                    v3_mint_fields_10718]])
                                                                    [f_tailList_10820
                                                                    v3_mint_fields_10718]])]))
                                                                    [f_sndPair_10823
                                                                    v3_mint_pair_10715]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_scriptInfo_10660]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_163_10701]])]))
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_161_10699]])]))
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_159_10697]])]))
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_157_10695]])]))
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_155_10693]])]))
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_153_10691]])]))
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_151_10689]])]))
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_149_10687]])]))
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_147_10685]])]))
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_145_10683]])]))
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_143_10681]])]))
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_141_10679]])]))
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_139_10677]])]))
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_137_10675]])]))
                                                                    [f_tailList_10820
                                                                    v3_txinfo_fields_10673]])]))
                                                                    [f_sndPair_10823
                                                                    v3_txinfo_pair_10670]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    NFT_TRANSACTION_10654]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_10819
                                                                    v3_shape_tail_214_10656]])
                                                                    [f_tailList_10820
                                                                    v3_shape_tail_214_10656]])]))
                                                                [f_headList_10819
                                                                  v3_shape_tail_212_10653]])
                                                             [f_tailList_10820
                                                               v3_shape_tail_212_10653]])]))
                                                    [f_headList_10819
                                                      v3_ctx_fields_10651]])
                                                 [f_tailList_10820
                                                   v3_ctx_fields_10651]])]))
                                        [f_sndPair_10823 v3_ctx_pair_10648]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_10813
                      [(lam x_10814
                         [f_10813 (lam v_10815 [x_10814 x_10814 v_10815])])
                        (lam x_10816
                          [f_10813 (lam v_10817 [x_10816 x_10816 v_10817])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])