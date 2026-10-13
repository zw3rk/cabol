(program 1.1.0
(lam ctx_0
  [(lam nil_181_5740
     [(lam idx_d_182_5741
        [(lam ref_list_183_5742
           [(lam hash_d_184_5743
              [(lam ref_fields_185_5744
                 [(lam MINT_AUTHORITY_UTXO_5745
                    [(lam v3_ctx_pair_5746
                       [(lam v3_ctx_tag_5747
                          [(lam v3_shape_tag_equal_176_5748
                             (force
                               [(force (builtin ifThenElse))
                                 v3_shape_tag_equal_176_5748
                                 (delay
                                   [(lam v3_ctx_fields_5749
                                      [(lam v3_shape_tail_165_5750
                                         [(lam NFT_TRANSACTION_5751
                                            [(lam v3_shape_tail_166_5752
                                               [(lam MINT_REDEEMER_5753
                                                  [(lam v3_shape_tail_167_5754
                                                     [(lam v3_scriptInfo_5755
                                                        [(lam v3_shape_is_null_168_5756
                                                           (force
                                                             [(force
                                                                (builtin ifThenElse))
                                                               v3_shape_is_null_168_5756
                                                               (delay
                                                                 [(lam v3_txinfo_pair_5757
                                                                    [(lam v3_txinfo_tag_5758
                                                                    [(lam v3_shape_tag_equal_160_5759
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_160_5759
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5760
                                                                    [(lam v3_shape_tail_126_5761
                                                                    [(lam v3_shape_tail_127_5762
                                                                    [(lam v3_shape_tail_128_5763
                                                                    [(lam v3_shape_tail_129_5764
                                                                    [(lam v3_shape_tail_130_5765
                                                                    [(lam v3_shape_tail_131_5766
                                                                    [(lam v3_shape_tail_132_5767
                                                                    [(lam v3_shape_tail_133_5768
                                                                    [(lam v3_shape_tail_134_5769
                                                                    [(lam v3_shape_tail_135_5770
                                                                    [(lam v3_shape_tail_136_5771
                                                                    [(lam v3_shape_tail_137_5772
                                                                    [(lam v3_shape_tail_138_5773
                                                                    [(lam v3_shape_tail_139_5774
                                                                    [(lam v3_shape_tail_140_5775
                                                                    [(lam v3_shape_tail_141_5776
                                                                    [(lam v3_shape_is_null_142_5777
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_142_5777
                                                                    (delay
                                                                    [(lam v3_mint_pair_5778
                                                                    [(lam v3_mint_tag_5779
                                                                    [(lam v3_shape_tag_equal_121_5780
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_121_5780
                                                                    (delay
                                                                    [(lam v3_mint_fields_5781
                                                                    [(lam v3_shape_tail_116_5782
                                                                    [(lam v3_mint_currency_data_5783
                                                                    [(lam v3_shape_is_null_117_5784
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_117_5784
                                                                    (delay
                                                                    [(lam v3_mint_currency_bytes_5785
                                                                    [(lam v3_mint_currency_roundtrip_5786
                                                                    [(lam v3_mint_currency_valid_5787
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_mint_currency_valid_5787
                                                                    (delay
                                                                    [(lam link_fields_cached_nft_transaction_1_5790
                                                                    [(lam count_items_6_5807
                                                                    [(lam pair_31_5808
                                                                    [(lam txfields_29_5809
                                                                    [(lam fld_26_5810
                                                                    [(lam fld_list_27_5811
                                                                    [(lam WS_MINTED_ASSET_COUNT_5812
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINTED_ASSET_COUNT_5812
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam pair_78_5813
                                                                    [(lam txfields_68_5814
                                                                    [(lam tl_69_5815
                                                                    [(lam tl_70_5816
                                                                    [(lam tl_71_5817
                                                                    [(lam tl_72_5818
                                                                    [(lam mint_38_5819
                                                                    [(lam mentries_39_5820
                                                                    [(lam count_assets_40_5849
                                                                    [(lam WS_MINTED_ASSET_COUNT_5850
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINTED_ASSET_COUNT_5850
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam WS_MINTED_ASSET_QTY_uw_107_5862
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsInteger)
                                                                    WS_MINTED_ASSET_QTY_uw_107_5862
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unIData)
                                                                    [(lam mentries_95_5856
                                                                    [(lam elem_97_5857
                                                                    [(lam inner_map_99_5858
                                                                    [(lam inner_entries_100_5859
                                                                    [(lam inner_head_101_5860
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    inner_head_101_5860])
                                                                    [(force
                                                                    (builtin headList))
                                                                    inner_entries_100_5859]])
                                                                    [(builtin unMapData)
                                                                    inner_map_99_5858]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    elem_97_5857]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    mentries_95_5856]])
                                                                    [(builtin unMapData)
                                                                    [(lam link_record_tail_85_5851
                                                                    [(lam link_record_tail_86_5852
                                                                    [(lam link_record_tail_87_5853
                                                                    [(lam link_record_tail_88_5854
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_record_tail_88_5854])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_87_5853]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_86_5852]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_record_tail_85_5851]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_nft_transaction_1_5790]]]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [count_assets_40_5849
                                                                    mentries_39_5820
                                                                    (con integer 0)]])
                                                                    [(lam f_5844
                                                                    [(lam x_5847
                                                                    [f_5844
                                                                    (lam v_5848
                                                                    [x_5847
                                                                    x_5847
                                                                    v_5848])])
                                                                    (lam x_5845
                                                                    [f_5844
                                                                    (lam v_5846
                                                                    [x_5845
                                                                    x_5845
                                                                    v_5846])])])
                                                                    (lam self_5821
                                                                    (lam entries_41_5822
                                                                    (lam acc_42_5823
                                                                    [(lam empty_43_5824
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    empty_43_5824
                                                                    (delay
                                                                    acc_42_5823)
                                                                    (delay
                                                                    [(lam entry_45_5825
                                                                    [(lam epol_47_5826
                                                                    [(lam rest_49_5827
                                                                    [(lam match_51_5828
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    match_51_5828
                                                                    (delay
                                                                    [(lam imap_53_5829
                                                                    [(lam ientries_55_5830
                                                                    [(lam count_inner_57_5842
                                                                    [(lam nacc_66_5843
                                                                    [self_5821
                                                                    rest_49_5827
                                                                    nacc_66_5843])
                                                                    [count_inner_57_5842
                                                                    ientries_55_5830
                                                                    acc_42_5823]])
                                                                    [(lam f_5837
                                                                    [(lam x_5840
                                                                    [f_5837
                                                                    (lam v_5841
                                                                    [x_5840
                                                                    x_5840
                                                                    v_5841])])
                                                                    (lam x_5838
                                                                    [f_5837
                                                                    (lam v_5839
                                                                    [x_5838
                                                                    x_5838
                                                                    v_5839])])])
                                                                    (lam inner_self_5831
                                                                    (lam ilist_58_5832
                                                                    (lam iacc_59_5833
                                                                    [(lam iempty_60_5834
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    iempty_60_5834
                                                                    (delay
                                                                    iacc_59_5833)
                                                                    (delay
                                                                    [(lam itail_62_5835
                                                                    [(lam niacc_65_5836
                                                                    [inner_self_5831
                                                                    itail_62_5835
                                                                    niacc_65_5836])
                                                                    [(builtin addInteger)
                                                                    iacc_59_5833
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    ilist_58_5832]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    ilist_58_5832]])))]])
                                                                    [(builtin unMapData)
                                                                    imap_53_5829]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    entry_45_5825]])
                                                                    (delay
                                                                    [self_5821
                                                                    rest_49_5827
                                                                    acc_42_5823])]))
                                                                    [(builtin equalsData)
                                                                    epol_47_5826
                                                                    v3_mint_currency_roundtrip_5786]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    entries_41_5822]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    entry_45_5825]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    entries_41_5822]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    entries_41_5822]])))]])
                                                                    [(builtin unMapData)
                                                                    mint_38_5819]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_72_5818]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_71_5817]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_70_5816]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_69_5815]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_68_5814]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_78_5813]])
                                                                    [(builtin unConstrData)
                                                                    NFT_TRANSACTION_5751]])
                                                                    (delay
                                                                    (error))]))
                                                                    [count_items_6_5807
                                                                    fld_list_27_5811
                                                                    (con integer 0)]])
                                                                    [(builtin unListData)
                                                                    fld_26_5810]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    txfields_29_5809]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_31_5808]])
                                                                    [(builtin unConstrData)
                                                                    NFT_TRANSACTION_5751]])
                                                                    [(lam f_5802
                                                                    [(lam x_5805
                                                                    [f_5802
                                                                    (lam v_5806
                                                                    [x_5805
                                                                    x_5805
                                                                    v_5806])])
                                                                    (lam x_5803
                                                                    [f_5802
                                                                    (lam v_5804
                                                                    [x_5803
                                                                    x_5803
                                                                    v_5804])])])
                                                                    (lam self_25_5791
                                                                    (lam lst_7_5792
                                                                    (lam acc_8_5793
                                                                    [(lam is_null_14_5794
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_null_14_5794
                                                                    (delay
                                                                    acc_8_5793)
                                                                    (delay
                                                                    [(lam head_15_5795
                                                                    [(lam ii_pair_19_5796
                                                                    [(lam ii_fields_20_5797
                                                                    [(lam ii_ref_21_5798
                                                                    [(lam is_eq_16_5799
                                                                    [(lam tail_17_5800
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_eq_16_5799
                                                                    (delay
                                                                    [(lam new_acc_18_5801
                                                                    [self_25_5791
                                                                    tail_17_5800
                                                                    new_acc_18_5801])
                                                                    [(builtin addInteger)
                                                                    acc_8_5793
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self_25_5791
                                                                    tail_17_5800
                                                                    acc_8_5793])]))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_7_5792]])
                                                                    [(builtin equalsData)
                                                                    ii_ref_21_5798
                                                                    MINT_AUTHORITY_UTXO_5745]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ii_fields_20_5797]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ii_pair_19_5796]])
                                                                    [(builtin unConstrData)
                                                                    head_15_5795]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_7_5792]])]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_7_5792]])))]])
                                                                    [(lam link_record_pair_2_5788
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    link_record_pair_2_5788])
                                                                    [(builtin unConstrData)
                                                                    NFT_TRANSACTION_5751]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    v3_mint_currency_data_5783
                                                                    v3_mint_currency_roundtrip_5786]])
                                                                    [(builtin bData)
                                                                    v3_mint_currency_bytes_5785]])
                                                                    [(builtin unBData)
                                                                    v3_mint_currency_data_5783]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_116_5782]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_mint_fields_5781]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_mint_fields_5781]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_mint_pair_5778]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_mint_tag_5779
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_mint_pair_5778]])
                                                                    [(builtin unConstrData)
                                                                    v3_scriptInfo_5755]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_141_5776]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_140_5775]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_139_5774]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_138_5773]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_137_5772]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_136_5771]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_135_5770]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_134_5769]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_133_5768]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_132_5767]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_131_5766]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_130_5765]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_129_5764]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_128_5763]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_127_5762]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_126_5761]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_txinfo_fields_5760]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_txinfo_pair_5757]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_txinfo_tag_5758
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_txinfo_pair_5757]])
                                                                   [(builtin unConstrData)
                                                                    NFT_TRANSACTION_5751]])
                                                               (delay (error))]))
                                                          [(force
                                                             (builtin nullList))
                                                            v3_shape_tail_167_5754]])
                                                       [(force
                                                          (builtin headList))
                                                         v3_shape_tail_166_5752]])
                                                    [(force (builtin tailList))
                                                      v3_shape_tail_166_5752]])
                                                 [(force (builtin headList))
                                                   v3_shape_tail_165_5750]])
                                              [(force (builtin tailList))
                                                v3_shape_tail_165_5750]])
                                           [(force (builtin headList))
                                             v3_ctx_fields_5749]])
                                        [(force (builtin tailList))
                                          v3_ctx_fields_5749]])
                                     [(force (force (builtin sndPair)))
                                       v3_ctx_pair_5746]])
                                 (delay (error))]))
                            [(builtin equalsInteger)
                              v3_ctx_tag_5747
                              (con integer 0)]])
                         [(force (force (builtin fstPair))) v3_ctx_pair_5746]])
                      [(builtin unConstrData) ctx_0]])
                   [(builtin constrData) (con integer 0) ref_fields_185_5744]])
                [(force (builtin mkCons)) hash_d_184_5743 ref_list_183_5742]])
             [(builtin bData)
               (con bytestring #b4a3c2d1e5f6789012345678901234567890123456789012345678901234)]])
          [(force (builtin mkCons)) idx_d_182_5741 nil_181_5740]])
       [(builtin iData) (con integer 0)]])
    [(builtin mkNilData) (con unit ())]]))