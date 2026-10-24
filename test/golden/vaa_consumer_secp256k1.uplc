(program 1.1.0
[(lam f_ifThenElse_627011
   [(lam f_headList_627012
      [(lam f_tailList_627013
         [(lam f_nullList_627014
            [(lam f_dropList_627015
               [(lam f_fstPair_627016
                  [(lam f_sndPair_627017
                     [(lam factor_627018
                        [(lam Z_626947
                           (lam ctx_0
                             (case
                               [(builtin equalsInteger)
                                 [(force (builtin chooseData))
                                   ctx_0
                                   (lam choose_data_case_619682
                                     (con integer 0))
                                   (lam choose_data_case_619681
                                     (con integer 1))
                                   (lam choose_data_case_619680
                                     (con integer 2))
                                   (lam choose_data_case_619679
                                     (con integer 3))
                                   (lam choose_data_case_619678
                                     (con integer 4))
                                   (lam choose_data_case_619677
                                     (con integer 5))]
                                 (con integer 0)]
                               (error)
                               [(lam VAA_NULLIFIER_POLICY_619676
                                  [(lam v3_ctx_pair_619685
                                     (case
                                       v3_ctx_pair_619685
                                       (lam pv11_pair_a_626959
                                         (lam pv11_pair_b_626960
                                           (case
                                             [(builtin equalsInteger)
                                               pv11_pair_a_626959
                                               (con integer 0)]
                                             (error)
                                             [(lam v3_ctx_fields_619688
                                                (case
                                                  v3_ctx_fields_619688
                                                  (lam pv11_list_h_627009
                                                    (lam pv11_list_t_627010
                                                      [(lam v3_shape_tail_312_619690
                                                         [(lam VAA_TRANSACTION_619691
                                                            (case
                                                              v3_shape_tail_312_619690
                                                              (lam pv11_list_h_627007
                                                                (lam pv11_list_t_627008
                                                                  [(lam v3_shape_tail_314_619693
                                                                    [(lam VAA_REDEEMER_619694
                                                                    (case
                                                                    v3_shape_tail_314_619693
                                                                    (lam pv11_list_h_627005
                                                                    (lam pv11_list_t_627006
                                                                    [(lam v3_shape_tail_316_619696
                                                                    [(lam SCRIPT_INFO_619697
                                                                    (case
                                                                    v3_shape_tail_316_619696
                                                                    (lam pv11_list_h_627003
                                                                    (lam pv11_list_t_627004
                                                                    (error)))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    VAA_TRANSACTION_619691
                                                                    (lam choose_data_case_619704
                                                                    (con integer 0))
                                                                    (lam choose_data_case_619703
                                                                    (con integer 1))
                                                                    (lam choose_data_case_619702
                                                                    (con integer 2))
                                                                    (lam choose_data_case_619701
                                                                    (con integer 3))
                                                                    (lam choose_data_case_619700
                                                                    (con integer 4))
                                                                    (lam choose_data_case_619699
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_txinfo_pair_619707
                                                                    (case
                                                                    v3_txinfo_pair_619707
                                                                    (lam pv11_pair_a_626957
                                                                    (lam pv11_pair_b_626958
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_626957
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_txinfo_fields_619710
                                                                    (case
                                                                    v3_txinfo_fields_619710
                                                                    (lam pv11_list_h_627001
                                                                    (lam pv11_list_t_627002
                                                                    [(lam v3_shape_tail_237_619712
                                                                    (case
                                                                    v3_shape_tail_237_619712
                                                                    (lam pv11_list_h_626999
                                                                    (lam pv11_list_t_627000
                                                                    [(lam v3_shape_tail_239_619714
                                                                    (case
                                                                    v3_shape_tail_239_619714
                                                                    (lam pv11_list_h_626997
                                                                    (lam pv11_list_t_626998
                                                                    [(lam v3_shape_tail_241_619716
                                                                    (case
                                                                    v3_shape_tail_241_619716
                                                                    (lam pv11_list_h_626995
                                                                    (lam pv11_list_t_626996
                                                                    [(lam v3_shape_tail_243_619718
                                                                    (case
                                                                    v3_shape_tail_243_619718
                                                                    (lam pv11_list_h_626993
                                                                    (lam pv11_list_t_626994
                                                                    [(lam v3_shape_tail_245_619720
                                                                    (case
                                                                    v3_shape_tail_245_619720
                                                                    (lam pv11_list_h_626991
                                                                    (lam pv11_list_t_626992
                                                                    [(lam v3_shape_tail_247_619722
                                                                    (case
                                                                    v3_shape_tail_247_619722
                                                                    (lam pv11_list_h_626989
                                                                    (lam pv11_list_t_626990
                                                                    [(lam v3_shape_tail_249_619724
                                                                    (case
                                                                    v3_shape_tail_249_619724
                                                                    (lam pv11_list_h_626987
                                                                    (lam pv11_list_t_626988
                                                                    [(lam v3_shape_tail_251_619726
                                                                    (case
                                                                    v3_shape_tail_251_619726
                                                                    (lam pv11_list_h_626985
                                                                    (lam pv11_list_t_626986
                                                                    [(lam v3_shape_tail_253_619728
                                                                    (case
                                                                    v3_shape_tail_253_619728
                                                                    (lam pv11_list_h_626983
                                                                    (lam pv11_list_t_626984
                                                                    [(lam v3_shape_tail_255_619730
                                                                    (case
                                                                    v3_shape_tail_255_619730
                                                                    (lam pv11_list_h_626981
                                                                    (lam pv11_list_t_626982
                                                                    [(lam v3_shape_tail_257_619732
                                                                    (case
                                                                    v3_shape_tail_257_619732
                                                                    (lam pv11_list_h_626979
                                                                    (lam pv11_list_t_626980
                                                                    [(lam v3_shape_tail_259_619734
                                                                    (case
                                                                    v3_shape_tail_259_619734
                                                                    (lam pv11_list_h_626977
                                                                    (lam pv11_list_t_626978
                                                                    [(lam v3_shape_tail_261_619736
                                                                    (case
                                                                    v3_shape_tail_261_619736
                                                                    (lam pv11_list_h_626975
                                                                    (lam pv11_list_t_626976
                                                                    [(lam v3_shape_tail_263_619738
                                                                    (case
                                                                    v3_shape_tail_263_619738
                                                                    (lam pv11_list_h_626973
                                                                    (lam pv11_list_t_626974
                                                                    [(lam v3_shape_tail_265_619740
                                                                    (case
                                                                    v3_shape_tail_265_619740
                                                                    (lam pv11_list_h_626971
                                                                    (lam pv11_list_t_626972
                                                                    (case
                                                                    [f_nullList_627014
                                                                    pv11_list_t_626972]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_619697
                                                                    (lam choose_data_case_619749
                                                                    (con integer 0))
                                                                    (lam choose_data_case_619748
                                                                    (con integer 1))
                                                                    (lam choose_data_case_619747
                                                                    (con integer 2))
                                                                    (lam choose_data_case_619746
                                                                    (con integer 3))
                                                                    (lam choose_data_case_619745
                                                                    (con integer 4))
                                                                    (lam choose_data_case_619744
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_si_pair_619752
                                                                    (case
                                                                    v3_si_pair_619752
                                                                    (lam pv11_pair_a_626955
                                                                    (lam pv11_pair_b_626956
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_626955
                                                                    (con integer 1)]
                                                                    (error)
                                                                    [(lam v3_si_fields_619755
                                                                    (case
                                                                    v3_si_fields_619755
                                                                    (lam pv11_list_h_626969
                                                                    (lam pv11_list_t_626970
                                                                    [(lam v3_shape_tail_216_619757
                                                                    [(lam CURRENT_SPENDING_UTXO_619758
                                                                    (case
                                                                    v3_shape_tail_216_619757
                                                                    (lam pv11_list_h_626967
                                                                    (lam pv11_list_t_626968
                                                                    [(lam v3_shape_tail_218_619760
                                                                    [(lam v3_maybeDatum_619761
                                                                    (case
                                                                    v3_shape_tail_218_619760
                                                                    (lam pv11_list_h_626965
                                                                    (lam pv11_list_t_626966
                                                                    (error)))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_619761
                                                                    (lam choose_data_case_619768
                                                                    (con integer 0))
                                                                    (lam choose_data_case_619767
                                                                    (con integer 1))
                                                                    (lam choose_data_case_619766
                                                                    (con integer 2))
                                                                    (lam choose_data_case_619765
                                                                    (con integer 3))
                                                                    (lam choose_data_case_619764
                                                                    (con integer 4))
                                                                    (lam choose_data_case_619763
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_md_pair_619771
                                                                    (case
                                                                    v3_md_pair_619771
                                                                    (lam pv11_pair_a_626953
                                                                    (lam pv11_pair_b_626954
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_626953
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_md_fields_619774
                                                                    (case
                                                                    v3_md_fields_619774
                                                                    (lam pv11_list_h_626963
                                                                    (lam pv11_list_t_626964
                                                                    [(lam v3_shape_tail_200_619776
                                                                    [(lam VAA_DATUM_619777
                                                                    (case
                                                                    v3_shape_tail_200_619776
                                                                    (lam pv11_list_h_626961
                                                                    (lam pv11_list_t_626962
                                                                    (error)))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_sndPair_627017
                                                                    [(builtin unConstrData)
                                                                    VAA_REDEEMER_619694]]]]]
                                                                    [factor_627018
                                                                    VAA_REDEEMER_619694]]
                                                                    [(builtin equalsInteger)
                                                                    [factor_627018
                                                                    VAA_REDEEMER_619694]
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    [f_sndPair_627017
                                                                    [(builtin unConstrData)
                                                                    VAA_REDEEMER_619694]]]]]]]
                                                                    (con bool True))
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_sndPair_627017
                                                                    [(builtin unConstrData)
                                                                    VAA_REDEEMER_619694]]]]]
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    [f_sndPair_627017
                                                                    [(builtin unConstrData)
                                                                    VAA_REDEEMER_619694]]]]]]])])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam link_fields_cached_vaa_redeemer_47_619781
                                                                    [(lam WS_LOOKUP_IDX_uw_56_619784
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_56_619784
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_56_619784
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_56_619784
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_56_619784
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_56_619784
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_tailList_627013
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_81_619789
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_619789
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_619789
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_619789
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_619789
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_619789
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_619796
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_619796
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_619796
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_619796
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_619796
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_619796
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_619804
                                                                    (lam lookup_lst_180_619805
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_619805]
                                                                    [(lam lookup_head_p_182_619807
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_619807]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_619804
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_619805]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_619813
                                                                    (lam lookup_lst_165_619814
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_619814]
                                                                    [(lam lookup_head_p_167_619816
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_619816]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_619813
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_619814]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_619816]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_619814]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_619807]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_619805]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_619857
                                                                    (lam lookup_lst_180_619858
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_619858]
                                                                    [(lam lookup_head_p_182_619860
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_619860]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_619857
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_619858]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_619866
                                                                    (lam lookup_lst_165_619867
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_619867]
                                                                    [(lam lookup_head_p_167_619869
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_619869]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_619866
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_619867]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_619869]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_619867]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_619860]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_619858]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_619910
                                                                    (lam lookup_lst_180_619911
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_619911]
                                                                    [(lam lookup_head_p_182_619913
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_619913]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_619910
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_619911]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_619919
                                                                    (lam lookup_lst_165_619920
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_619920]
                                                                    [(lam lookup_head_p_167_619922
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_619922]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_619919
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_619920]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_619922]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_619920]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_619913]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_619911]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_619963
                                                                    (lam lookup_lst_180_619964
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_619964]
                                                                    [(lam lookup_head_p_182_619966
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_619966]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_619963
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_619964]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_619972
                                                                    (lam lookup_lst_165_619973
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_619973]
                                                                    [(lam lookup_head_p_167_619975
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_619975]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_619972
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_619973]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_619975]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_619973]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_619966]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_619964]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620016
                                                                    (lam lookup_lst_180_620017
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620017]
                                                                    [(lam lookup_head_p_182_620019
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620019]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620016
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620017]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620025
                                                                    (lam lookup_lst_165_620026
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620026]
                                                                    [(lam lookup_head_p_167_620028
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620028]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620025
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620026]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620028]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620026]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620019]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620017]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_620079
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620079
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620079
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620079
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620079
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620079
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620087
                                                                    (lam lookup_lst_180_620088
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620088]
                                                                    [(lam lookup_head_p_182_620090
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620090]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620087
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620088]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620096
                                                                    (lam lookup_lst_165_620097
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620097]
                                                                    [(lam lookup_head_p_167_620099
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620099]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620096
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620097]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620099]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620097]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620090]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620088]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620140
                                                                    (lam lookup_lst_180_620141
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620141]
                                                                    [(lam lookup_head_p_182_620143
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620143]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620140
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620141]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620149
                                                                    (lam lookup_lst_165_620150
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620150]
                                                                    [(lam lookup_head_p_167_620152
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620152]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620149
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620150]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620152]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620150]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620143]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620141]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620193
                                                                    (lam lookup_lst_180_620194
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620194]
                                                                    [(lam lookup_head_p_182_620196
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620196]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620193
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620194]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620202
                                                                    (lam lookup_lst_165_620203
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620203]
                                                                    [(lam lookup_head_p_167_620205
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620205]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620202
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620203]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620205]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620203]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620196]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620194]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620246
                                                                    (lam lookup_lst_180_620247
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620247]
                                                                    [(lam lookup_head_p_182_620249
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620249]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620246
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620247]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620255
                                                                    (lam lookup_lst_165_620256
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620256]
                                                                    [(lam lookup_head_p_167_620258
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620258]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620255
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620256]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620258]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620256]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620249]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620247]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620299
                                                                    (lam lookup_lst_180_620300
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620300]
                                                                    [(lam lookup_head_p_182_620302
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620302]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620299
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620300]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620308
                                                                    (lam lookup_lst_165_620309
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620309]
                                                                    [(lam lookup_head_p_167_620311
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620311]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620308
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620309]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620311]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620309]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620302]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620300]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_620362
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620362
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620362
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620362
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620362
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620362
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620370
                                                                    (lam lookup_lst_180_620371
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620371]
                                                                    [(lam lookup_head_p_182_620373
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620373]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620370
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620371]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620379
                                                                    (lam lookup_lst_165_620380
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620380]
                                                                    [(lam lookup_head_p_167_620382
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620382]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620379
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620380]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620382]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620380]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620373]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620371]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620423
                                                                    (lam lookup_lst_180_620424
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620424]
                                                                    [(lam lookup_head_p_182_620426
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620426]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620423
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620424]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620432
                                                                    (lam lookup_lst_165_620433
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620433]
                                                                    [(lam lookup_head_p_167_620435
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620435]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620432
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620433]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620435]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620433]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620426]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620424]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620476
                                                                    (lam lookup_lst_180_620477
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620477]
                                                                    [(lam lookup_head_p_182_620479
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620479]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620476
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620477]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620485
                                                                    (lam lookup_lst_165_620486
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620486]
                                                                    [(lam lookup_head_p_167_620488
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620488]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620485
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620486]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620488]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620486]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620479]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620477]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620529
                                                                    (lam lookup_lst_180_620530
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620530]
                                                                    [(lam lookup_head_p_182_620532
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620532]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620529
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620530]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620538
                                                                    (lam lookup_lst_165_620539
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620539]
                                                                    [(lam lookup_head_p_167_620541
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620541]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620538
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620539]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620541]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620539]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620532]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620530]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620582
                                                                    (lam lookup_lst_180_620583
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620583]
                                                                    [(lam lookup_head_p_182_620585
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620585]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620582
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620583]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620591
                                                                    (lam lookup_lst_165_620592
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620592]
                                                                    [(lam lookup_head_p_167_620594
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620594]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620591
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620592]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620594]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620592]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620585]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620583]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_620645
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620645
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620645
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620645
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620645
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620645
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620653
                                                                    (lam lookup_lst_180_620654
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620654]
                                                                    [(lam lookup_head_p_182_620656
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620656]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620653
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620654]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620662
                                                                    (lam lookup_lst_165_620663
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620663]
                                                                    [(lam lookup_head_p_167_620665
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620665]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620662
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620663]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620665]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620663]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620656]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620654]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620706
                                                                    (lam lookup_lst_180_620707
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620707]
                                                                    [(lam lookup_head_p_182_620709
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620709]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620706
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620707]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620715
                                                                    (lam lookup_lst_165_620716
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620716]
                                                                    [(lam lookup_head_p_167_620718
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620718]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620715
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620716]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620718]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620716]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620709]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620707]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620759
                                                                    (lam lookup_lst_180_620760
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620760]
                                                                    [(lam lookup_head_p_182_620762
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620762]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620759
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620760]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620768
                                                                    (lam lookup_lst_165_620769
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620769]
                                                                    [(lam lookup_head_p_167_620771
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620771]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620768
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620769]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620771]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620769]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620762]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620760]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620812
                                                                    (lam lookup_lst_180_620813
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620813]
                                                                    [(lam lookup_head_p_182_620815
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620815]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620812
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620813]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620821
                                                                    (lam lookup_lst_165_620822
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620822]
                                                                    [(lam lookup_head_p_167_620824
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620824]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620821
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620822]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620824]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620822]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620815]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620813]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620865
                                                                    (lam lookup_lst_180_620866
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620866]
                                                                    [(lam lookup_head_p_182_620868
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620868]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620865
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620866]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620874
                                                                    (lam lookup_lst_165_620875
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620875]
                                                                    [(lam lookup_head_p_167_620877
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620877]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620874
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620875]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620877]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620875]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620868]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620866]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_620928
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620928
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620928
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620928
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620928
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_620928
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620936
                                                                    (lam lookup_lst_180_620937
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620937]
                                                                    [(lam lookup_head_p_182_620939
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620939]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620936
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620937]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620945
                                                                    (lam lookup_lst_165_620946
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620946]
                                                                    [(lam lookup_head_p_167_620948
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_620948]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620945
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620946]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_620948]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620946]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620939]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620937]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_620989
                                                                    (lam lookup_lst_180_620990
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_620990]
                                                                    [(lam lookup_head_p_182_620992
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_620992]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_620989
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_620990]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_620998
                                                                    (lam lookup_lst_165_620999
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_620999]
                                                                    [(lam lookup_head_p_167_621001
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621001]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_620998
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_620999]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621001]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_620999]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_620992]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_620990]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621042
                                                                    (lam lookup_lst_180_621043
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621043]
                                                                    [(lam lookup_head_p_182_621045
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621045]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621042
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621043]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621051
                                                                    (lam lookup_lst_165_621052
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621052]
                                                                    [(lam lookup_head_p_167_621054
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621054]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621051
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621052]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621054]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621052]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621045]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621043]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621095
                                                                    (lam lookup_lst_180_621096
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621096]
                                                                    [(lam lookup_head_p_182_621098
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621098]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621095
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621096]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621104
                                                                    (lam lookup_lst_165_621105
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621105]
                                                                    [(lam lookup_head_p_167_621107
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621107]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621104
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621105]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621107]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621105]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621098]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621096]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621148
                                                                    (lam lookup_lst_180_621149
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621149]
                                                                    [(lam lookup_head_p_182_621151
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621151]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621148
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621149]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621157
                                                                    (lam lookup_lst_165_621158
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621158]
                                                                    [(lam lookup_head_p_167_621160
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621160]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621157
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621158]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621160]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621158]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621151]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621149]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 2)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_tailList_627013
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_81_621218
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_621218
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_621218
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_621218
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_621218
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_621218
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_621225
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621225
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621225
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621225
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621225
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621225
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621233
                                                                    (lam lookup_lst_180_621234
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621234]
                                                                    [(lam lookup_head_p_182_621236
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621236]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621233
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621234]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621242
                                                                    (lam lookup_lst_165_621243
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621243]
                                                                    [(lam lookup_head_p_167_621245
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621245]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621242
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621243]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621245]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621243]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621236]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621234]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621286
                                                                    (lam lookup_lst_180_621287
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621287]
                                                                    [(lam lookup_head_p_182_621289
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621289]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621286
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621287]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621295
                                                                    (lam lookup_lst_165_621296
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621296]
                                                                    [(lam lookup_head_p_167_621298
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621298]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621295
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621296]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621298]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621296]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621289]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621287]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621339
                                                                    (lam lookup_lst_180_621340
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621340]
                                                                    [(lam lookup_head_p_182_621342
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621342]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621339
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621340]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621348
                                                                    (lam lookup_lst_165_621349
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621349]
                                                                    [(lam lookup_head_p_167_621351
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621351]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621348
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621349]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621351]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621349]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621342]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621340]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621392
                                                                    (lam lookup_lst_180_621393
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621393]
                                                                    [(lam lookup_head_p_182_621395
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621395]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621392
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621393]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621401
                                                                    (lam lookup_lst_165_621402
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621402]
                                                                    [(lam lookup_head_p_167_621404
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621404]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621401
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621402]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621404]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621402]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621395]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621393]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621445
                                                                    (lam lookup_lst_180_621446
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621446]
                                                                    [(lam lookup_head_p_182_621448
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621448]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621445
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621446]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621454
                                                                    (lam lookup_lst_165_621455
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621455]
                                                                    [(lam lookup_head_p_167_621457
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621457]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621454
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621455]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621457]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621455]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621448]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621446]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_621508
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621508
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621508
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621508
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621508
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621508
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621516
                                                                    (lam lookup_lst_180_621517
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621517]
                                                                    [(lam lookup_head_p_182_621519
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621519]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621516
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621517]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621525
                                                                    (lam lookup_lst_165_621526
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621526]
                                                                    [(lam lookup_head_p_167_621528
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621528]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621525
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621526]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621528]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621526]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621519]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621517]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621569
                                                                    (lam lookup_lst_180_621570
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621570]
                                                                    [(lam lookup_head_p_182_621572
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621572]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621569
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621570]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621578
                                                                    (lam lookup_lst_165_621579
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621579]
                                                                    [(lam lookup_head_p_167_621581
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621581]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621578
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621579]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621581]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621579]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621572]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621570]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621622
                                                                    (lam lookup_lst_180_621623
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621623]
                                                                    [(lam lookup_head_p_182_621625
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621625]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621622
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621623]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621631
                                                                    (lam lookup_lst_165_621632
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621632]
                                                                    [(lam lookup_head_p_167_621634
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621634]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621631
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621632]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621634]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621632]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621625]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621623]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621675
                                                                    (lam lookup_lst_180_621676
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621676]
                                                                    [(lam lookup_head_p_182_621678
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621678]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621675
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621676]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621684
                                                                    (lam lookup_lst_165_621685
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621685]
                                                                    [(lam lookup_head_p_167_621687
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621687]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621684
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621685]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621687]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621685]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621678]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621676]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621728
                                                                    (lam lookup_lst_180_621729
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621729]
                                                                    [(lam lookup_head_p_182_621731
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621731]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621728
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621729]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621737
                                                                    (lam lookup_lst_165_621738
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621738]
                                                                    [(lam lookup_head_p_167_621740
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621740]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621737
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621738]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621740]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621738]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621731]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621729]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_621791
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621791
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621791
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621791
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621791
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_621791
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621799
                                                                    (lam lookup_lst_180_621800
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621800]
                                                                    [(lam lookup_head_p_182_621802
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621802]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621799
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621800]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621808
                                                                    (lam lookup_lst_165_621809
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621809]
                                                                    [(lam lookup_head_p_167_621811
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621811]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621808
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621809]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621811]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621809]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621802]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621800]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621852
                                                                    (lam lookup_lst_180_621853
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621853]
                                                                    [(lam lookup_head_p_182_621855
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621855]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621852
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621853]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621861
                                                                    (lam lookup_lst_165_621862
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621862]
                                                                    [(lam lookup_head_p_167_621864
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621864]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621861
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621862]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621864]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621862]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621855]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621853]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621905
                                                                    (lam lookup_lst_180_621906
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621906]
                                                                    [(lam lookup_head_p_182_621908
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621908]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621905
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621906]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621914
                                                                    (lam lookup_lst_165_621915
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621915]
                                                                    [(lam lookup_head_p_167_621917
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621917]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621914
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621915]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621917]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621915]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621908]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621906]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_621958
                                                                    (lam lookup_lst_180_621959
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_621959]
                                                                    [(lam lookup_head_p_182_621961
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_621961]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_621958
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_621959]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_621967
                                                                    (lam lookup_lst_165_621968
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_621968]
                                                                    [(lam lookup_head_p_167_621970
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_621970]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_621967
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_621968]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_621970]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_621968]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_621961]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_621959]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622011
                                                                    (lam lookup_lst_180_622012
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622012]
                                                                    [(lam lookup_head_p_182_622014
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622014]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622011
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622012]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622020
                                                                    (lam lookup_lst_165_622021
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622021]
                                                                    [(lam lookup_head_p_167_622023
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622023]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622020
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622021]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622023]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622021]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622014]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622012]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_622074
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622074
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622074
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622074
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622074
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622074
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622082
                                                                    (lam lookup_lst_180_622083
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622083]
                                                                    [(lam lookup_head_p_182_622085
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622085]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622082
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622083]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622091
                                                                    (lam lookup_lst_165_622092
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622092]
                                                                    [(lam lookup_head_p_167_622094
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622094]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622091
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622092]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622094]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622092]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622085]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622083]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622135
                                                                    (lam lookup_lst_180_622136
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622136]
                                                                    [(lam lookup_head_p_182_622138
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622138]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622135
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622136]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622144
                                                                    (lam lookup_lst_165_622145
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622145]
                                                                    [(lam lookup_head_p_167_622147
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622147]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622144
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622145]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622147]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622145]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622138]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622136]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622188
                                                                    (lam lookup_lst_180_622189
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622189]
                                                                    [(lam lookup_head_p_182_622191
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622191]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622188
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622189]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622197
                                                                    (lam lookup_lst_165_622198
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622198]
                                                                    [(lam lookup_head_p_167_622200
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622200]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622197
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622198]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622200]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622198]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622191]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622189]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622241
                                                                    (lam lookup_lst_180_622242
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622242]
                                                                    [(lam lookup_head_p_182_622244
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622244]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622241
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622242]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622250
                                                                    (lam lookup_lst_165_622251
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622251]
                                                                    [(lam lookup_head_p_167_622253
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622253]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622250
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622251]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622253]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622251]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622244]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622242]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622294
                                                                    (lam lookup_lst_180_622295
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622295]
                                                                    [(lam lookup_head_p_182_622297
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622297]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622294
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622295]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622303
                                                                    (lam lookup_lst_165_622304
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622304]
                                                                    [(lam lookup_head_p_167_622306
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622306]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622303
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622304]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622306]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622304]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622297]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622295]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_622357
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622357
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622357
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622357
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622357
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622357
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622365
                                                                    (lam lookup_lst_180_622366
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622366]
                                                                    [(lam lookup_head_p_182_622368
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622368]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622365
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622366]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622374
                                                                    (lam lookup_lst_165_622375
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622375]
                                                                    [(lam lookup_head_p_167_622377
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622377]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622374
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622375]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622377]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622375]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622368]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622366]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622418
                                                                    (lam lookup_lst_180_622419
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622419]
                                                                    [(lam lookup_head_p_182_622421
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622421]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622418
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622419]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622427
                                                                    (lam lookup_lst_165_622428
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622428]
                                                                    [(lam lookup_head_p_167_622430
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622430]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622427
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622428]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622430]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622428]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622421]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622419]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622471
                                                                    (lam lookup_lst_180_622472
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622472]
                                                                    [(lam lookup_head_p_182_622474
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622474]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622471
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622472]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622480
                                                                    (lam lookup_lst_165_622481
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622481]
                                                                    [(lam lookup_head_p_167_622483
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622483]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622480
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622481]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622483]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622481]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622474]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622472]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622524
                                                                    (lam lookup_lst_180_622525
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622525]
                                                                    [(lam lookup_head_p_182_622527
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622527]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622524
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622525]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622533
                                                                    (lam lookup_lst_165_622534
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622534]
                                                                    [(lam lookup_head_p_167_622536
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622536]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622533
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622534]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622536]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622534]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622527]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622525]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622577
                                                                    (lam lookup_lst_180_622578
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622578]
                                                                    [(lam lookup_head_p_182_622580
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622580]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622577
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622578]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622586
                                                                    (lam lookup_lst_165_622587
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622587]
                                                                    [(lam lookup_head_p_167_622589
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622589]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622586
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622587]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622589]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622587]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622580]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622578]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 2)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_tailList_627013
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_81_622647
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_622647
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_622647
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_622647
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_622647
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_622647
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_622654
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622654
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622654
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622654
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622654
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622654
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622662
                                                                    (lam lookup_lst_180_622663
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622663]
                                                                    [(lam lookup_head_p_182_622665
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622665]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622662
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622663]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622671
                                                                    (lam lookup_lst_165_622672
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622672]
                                                                    [(lam lookup_head_p_167_622674
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622674]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622671
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622672]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622674]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622672]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622665]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622663]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622715
                                                                    (lam lookup_lst_180_622716
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622716]
                                                                    [(lam lookup_head_p_182_622718
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622718]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622715
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622716]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622724
                                                                    (lam lookup_lst_165_622725
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622725]
                                                                    [(lam lookup_head_p_167_622727
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622727]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622724
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622725]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622727]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622725]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622718]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622716]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622768
                                                                    (lam lookup_lst_180_622769
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622769]
                                                                    [(lam lookup_head_p_182_622771
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622771]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622768
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622769]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622777
                                                                    (lam lookup_lst_165_622778
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622778]
                                                                    [(lam lookup_head_p_167_622780
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622780]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622777
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622778]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622780]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622778]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622771]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622769]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622821
                                                                    (lam lookup_lst_180_622822
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622822]
                                                                    [(lam lookup_head_p_182_622824
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622824]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622821
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622822]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622830
                                                                    (lam lookup_lst_165_622831
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622831]
                                                                    [(lam lookup_head_p_167_622833
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622833]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622830
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622831]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622833]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622831]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622824]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622822]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622874
                                                                    (lam lookup_lst_180_622875
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622875]
                                                                    [(lam lookup_head_p_182_622877
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622877]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622874
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622875]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622883
                                                                    (lam lookup_lst_165_622884
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622884]
                                                                    [(lam lookup_head_p_167_622886
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622886]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622883
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622884]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622886]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622884]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622877]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622875]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_622937
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622937
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622937
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622937
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622937
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_622937
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622945
                                                                    (lam lookup_lst_180_622946
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622946]
                                                                    [(lam lookup_head_p_182_622948
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_622948]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622945
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622946]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_622954
                                                                    (lam lookup_lst_165_622955
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_622955]
                                                                    [(lam lookup_head_p_167_622957
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_622957]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_622954
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_622955]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_622957]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_622955]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_622948]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622946]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_622998
                                                                    (lam lookup_lst_180_622999
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_622999]
                                                                    [(lam lookup_head_p_182_623001
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623001]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_622998
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_622999]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623007
                                                                    (lam lookup_lst_165_623008
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623008]
                                                                    [(lam lookup_head_p_167_623010
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623010]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623007
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623008]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623010]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623008]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623001]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_622999]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623051
                                                                    (lam lookup_lst_180_623052
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623052]
                                                                    [(lam lookup_head_p_182_623054
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623054]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623051
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623052]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623060
                                                                    (lam lookup_lst_165_623061
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623061]
                                                                    [(lam lookup_head_p_167_623063
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623063]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623060
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623061]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623063]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623061]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623054]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623052]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623104
                                                                    (lam lookup_lst_180_623105
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623105]
                                                                    [(lam lookup_head_p_182_623107
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623107]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623104
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623105]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623113
                                                                    (lam lookup_lst_165_623114
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623114]
                                                                    [(lam lookup_head_p_167_623116
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623116]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623113
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623114]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623116]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623114]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623107]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623105]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623157
                                                                    (lam lookup_lst_180_623158
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623158]
                                                                    [(lam lookup_head_p_182_623160
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623160]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623157
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623158]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623166
                                                                    (lam lookup_lst_165_623167
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623167]
                                                                    [(lam lookup_head_p_167_623169
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623169]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623166
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623167]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623169]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623167]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623160]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623158]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_623220
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623220
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623220
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623220
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623220
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623220
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623228
                                                                    (lam lookup_lst_180_623229
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623229]
                                                                    [(lam lookup_head_p_182_623231
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623231]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623228
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623229]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623237
                                                                    (lam lookup_lst_165_623238
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623238]
                                                                    [(lam lookup_head_p_167_623240
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623240]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623237
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623238]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623240]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623238]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623231]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623229]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623281
                                                                    (lam lookup_lst_180_623282
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623282]
                                                                    [(lam lookup_head_p_182_623284
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623284]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623281
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623282]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623290
                                                                    (lam lookup_lst_165_623291
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623291]
                                                                    [(lam lookup_head_p_167_623293
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623293]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623290
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623291]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623293]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623291]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623284]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623282]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623334
                                                                    (lam lookup_lst_180_623335
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623335]
                                                                    [(lam lookup_head_p_182_623337
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623337]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623334
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623335]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623343
                                                                    (lam lookup_lst_165_623344
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623344]
                                                                    [(lam lookup_head_p_167_623346
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623346]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623343
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623344]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623346]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623344]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623337]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623335]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623387
                                                                    (lam lookup_lst_180_623388
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623388]
                                                                    [(lam lookup_head_p_182_623390
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623390]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623387
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623388]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623396
                                                                    (lam lookup_lst_165_623397
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623397]
                                                                    [(lam lookup_head_p_167_623399
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623399]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623396
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623397]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623399]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623397]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623390]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623388]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623440
                                                                    (lam lookup_lst_180_623441
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623441]
                                                                    [(lam lookup_head_p_182_623443
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623443]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623440
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623441]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623449
                                                                    (lam lookup_lst_165_623450
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623450]
                                                                    [(lam lookup_head_p_167_623452
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623452]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623449
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623450]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623452]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623450]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623443]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623441]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_623503
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623503
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623503
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623503
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623503
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623503
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623511
                                                                    (lam lookup_lst_180_623512
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623512]
                                                                    [(lam lookup_head_p_182_623514
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623514]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623511
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623512]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623520
                                                                    (lam lookup_lst_165_623521
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623521]
                                                                    [(lam lookup_head_p_167_623523
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623523]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623520
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623521]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623523]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623521]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623514]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623512]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623564
                                                                    (lam lookup_lst_180_623565
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623565]
                                                                    [(lam lookup_head_p_182_623567
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623567]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623564
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623565]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623573
                                                                    (lam lookup_lst_165_623574
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623574]
                                                                    [(lam lookup_head_p_167_623576
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623576]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623573
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623574]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623576]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623574]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623567]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623565]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623617
                                                                    (lam lookup_lst_180_623618
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623618]
                                                                    [(lam lookup_head_p_182_623620
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623620]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623617
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623618]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623626
                                                                    (lam lookup_lst_165_623627
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623627]
                                                                    [(lam lookup_head_p_167_623629
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623629]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623626
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623627]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623629]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623627]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623620]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623618]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623670
                                                                    (lam lookup_lst_180_623671
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623671]
                                                                    [(lam lookup_head_p_182_623673
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623673]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623670
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623671]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623679
                                                                    (lam lookup_lst_165_623680
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623680]
                                                                    [(lam lookup_head_p_167_623682
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623682]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623679
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623680]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623682]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623680]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623673]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623671]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623723
                                                                    (lam lookup_lst_180_623724
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623724]
                                                                    [(lam lookup_head_p_182_623726
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623726]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623723
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623724]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623732
                                                                    (lam lookup_lst_165_623733
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623733]
                                                                    [(lam lookup_head_p_167_623735
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623735]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623732
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623733]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623735]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623733]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623726]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623724]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_623786
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623786
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623786
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623786
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623786
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_623786
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623794
                                                                    (lam lookup_lst_180_623795
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623795]
                                                                    [(lam lookup_head_p_182_623797
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623797]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623794
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623795]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623803
                                                                    (lam lookup_lst_165_623804
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623804]
                                                                    [(lam lookup_head_p_167_623806
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623806]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623803
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623804]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623806]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623804]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623797]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623795]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623847
                                                                    (lam lookup_lst_180_623848
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623848]
                                                                    [(lam lookup_head_p_182_623850
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623850]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623847
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623848]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623856
                                                                    (lam lookup_lst_165_623857
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623857]
                                                                    [(lam lookup_head_p_167_623859
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623859]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623856
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623857]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623859]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623857]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623850]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623848]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623900
                                                                    (lam lookup_lst_180_623901
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623901]
                                                                    [(lam lookup_head_p_182_623903
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623903]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623900
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623901]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623909
                                                                    (lam lookup_lst_165_623910
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623910]
                                                                    [(lam lookup_head_p_167_623912
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623912]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623909
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623910]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623912]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623910]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623903]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623901]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_623953
                                                                    (lam lookup_lst_180_623954
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_623954]
                                                                    [(lam lookup_head_p_182_623956
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_623956]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_623953
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_623954]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_623962
                                                                    (lam lookup_lst_165_623963
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_623963]
                                                                    [(lam lookup_head_p_167_623965
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_623965]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_623962
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_623963]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_623965]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_623963]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_623956]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_623954]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624006
                                                                    (lam lookup_lst_180_624007
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624007]
                                                                    [(lam lookup_head_p_182_624009
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624009]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624006
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624007]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624015
                                                                    (lam lookup_lst_165_624016
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624016]
                                                                    [(lam lookup_head_p_167_624018
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624018]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624015
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624016]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624018]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624016]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624009]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624007]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 2)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_tailList_627013
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_81_624076
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_624076
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_624076
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_624076
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_624076
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_624076
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_624083
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624083
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624083
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624083
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624083
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624083
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624091
                                                                    (lam lookup_lst_180_624092
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624092]
                                                                    [(lam lookup_head_p_182_624094
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624094]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624091
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624092]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624100
                                                                    (lam lookup_lst_165_624101
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624101]
                                                                    [(lam lookup_head_p_167_624103
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624103]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624100
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624101]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624103]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624101]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624094]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624092]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624144
                                                                    (lam lookup_lst_180_624145
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624145]
                                                                    [(lam lookup_head_p_182_624147
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624147]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624144
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624145]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624153
                                                                    (lam lookup_lst_165_624154
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624154]
                                                                    [(lam lookup_head_p_167_624156
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624156]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624153
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624154]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624156]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624154]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624147]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624145]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624197
                                                                    (lam lookup_lst_180_624198
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624198]
                                                                    [(lam lookup_head_p_182_624200
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624200]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624197
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624198]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624206
                                                                    (lam lookup_lst_165_624207
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624207]
                                                                    [(lam lookup_head_p_167_624209
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624209]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624206
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624207]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624209]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624207]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624200]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624198]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624250
                                                                    (lam lookup_lst_180_624251
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624251]
                                                                    [(lam lookup_head_p_182_624253
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624253]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624250
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624251]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624259
                                                                    (lam lookup_lst_165_624260
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624260]
                                                                    [(lam lookup_head_p_167_624262
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624262]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624259
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624260]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624262]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624260]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624253]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624251]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624303
                                                                    (lam lookup_lst_180_624304
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624304]
                                                                    [(lam lookup_head_p_182_624306
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624306]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624303
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624304]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624312
                                                                    (lam lookup_lst_165_624313
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624313]
                                                                    [(lam lookup_head_p_167_624315
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624315]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624312
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624313]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624315]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624313]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624306]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624304]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_624366
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624366
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624366
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624366
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624366
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624366
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624374
                                                                    (lam lookup_lst_180_624375
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624375]
                                                                    [(lam lookup_head_p_182_624377
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624377]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624374
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624375]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624383
                                                                    (lam lookup_lst_165_624384
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624384]
                                                                    [(lam lookup_head_p_167_624386
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624386]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624383
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624384]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624386]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624384]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624377]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624375]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624427
                                                                    (lam lookup_lst_180_624428
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624428]
                                                                    [(lam lookup_head_p_182_624430
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624430]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624427
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624428]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624436
                                                                    (lam lookup_lst_165_624437
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624437]
                                                                    [(lam lookup_head_p_167_624439
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624439]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624436
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624437]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624439]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624437]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624430]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624428]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624480
                                                                    (lam lookup_lst_180_624481
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624481]
                                                                    [(lam lookup_head_p_182_624483
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624483]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624480
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624481]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624489
                                                                    (lam lookup_lst_165_624490
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624490]
                                                                    [(lam lookup_head_p_167_624492
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624492]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624489
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624490]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624492]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624490]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624483]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624481]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624533
                                                                    (lam lookup_lst_180_624534
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624534]
                                                                    [(lam lookup_head_p_182_624536
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624536]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624533
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624534]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624542
                                                                    (lam lookup_lst_165_624543
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624543]
                                                                    [(lam lookup_head_p_167_624545
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624545]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624542
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624543]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624545]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624543]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624536]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624534]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624586
                                                                    (lam lookup_lst_180_624587
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624587]
                                                                    [(lam lookup_head_p_182_624589
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624589]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624586
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624587]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624595
                                                                    (lam lookup_lst_165_624596
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624596]
                                                                    [(lam lookup_head_p_167_624598
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624598]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624595
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624596]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624598]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624596]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624589]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624587]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_624649
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624649
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624649
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624649
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624649
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624649
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624657
                                                                    (lam lookup_lst_180_624658
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624658]
                                                                    [(lam lookup_head_p_182_624660
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624660]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624657
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624658]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624666
                                                                    (lam lookup_lst_165_624667
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624667]
                                                                    [(lam lookup_head_p_167_624669
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624669]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624666
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624667]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624669]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624667]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624660]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624658]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624710
                                                                    (lam lookup_lst_180_624711
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624711]
                                                                    [(lam lookup_head_p_182_624713
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624713]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624710
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624711]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624719
                                                                    (lam lookup_lst_165_624720
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624720]
                                                                    [(lam lookup_head_p_167_624722
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624722]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624719
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624720]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624722]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624720]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624713]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624711]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624763
                                                                    (lam lookup_lst_180_624764
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624764]
                                                                    [(lam lookup_head_p_182_624766
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624766]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624763
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624764]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624772
                                                                    (lam lookup_lst_165_624773
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624773]
                                                                    [(lam lookup_head_p_167_624775
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624775]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624772
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624773]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624775]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624773]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624766]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624764]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624816
                                                                    (lam lookup_lst_180_624817
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624817]
                                                                    [(lam lookup_head_p_182_624819
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624819]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624816
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624817]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624825
                                                                    (lam lookup_lst_165_624826
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624826]
                                                                    [(lam lookup_head_p_167_624828
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624828]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624825
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624826]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624828]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624826]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624819]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624817]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624869
                                                                    (lam lookup_lst_180_624870
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624870]
                                                                    [(lam lookup_head_p_182_624872
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624872]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624869
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624870]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624878
                                                                    (lam lookup_lst_165_624879
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624879]
                                                                    [(lam lookup_head_p_167_624881
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624881]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624878
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624879]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624881]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624879]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624872]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624870]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_624932
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624932
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624932
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624932
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624932
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_624932
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624940
                                                                    (lam lookup_lst_180_624941
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624941]
                                                                    [(lam lookup_head_p_182_624943
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624943]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624940
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624941]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_624949
                                                                    (lam lookup_lst_165_624950
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_624950]
                                                                    [(lam lookup_head_p_167_624952
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_624952]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_624949
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_624950]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_624952]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_624950]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624943]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624941]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_624993
                                                                    (lam lookup_lst_180_624994
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_624994]
                                                                    [(lam lookup_head_p_182_624996
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_624996]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_624993
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_624994]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625002
                                                                    (lam lookup_lst_165_625003
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625003]
                                                                    [(lam lookup_head_p_167_625005
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625005]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625002
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625003]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625005]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625003]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_624996]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_624994]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625046
                                                                    (lam lookup_lst_180_625047
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625047]
                                                                    [(lam lookup_head_p_182_625049
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625049]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625046
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625047]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625055
                                                                    (lam lookup_lst_165_625056
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625056]
                                                                    [(lam lookup_head_p_167_625058
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625058]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625055
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625056]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625058]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625056]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625049]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625047]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625099
                                                                    (lam lookup_lst_180_625100
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625100]
                                                                    [(lam lookup_head_p_182_625102
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625102]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625099
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625100]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625108
                                                                    (lam lookup_lst_165_625109
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625109]
                                                                    [(lam lookup_head_p_167_625111
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625111]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625108
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625109]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625111]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625109]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625102]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625100]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625152
                                                                    (lam lookup_lst_180_625153
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625153]
                                                                    [(lam lookup_head_p_182_625155
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625155]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625152
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625153]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625161
                                                                    (lam lookup_lst_165_625162
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625162]
                                                                    [(lam lookup_head_p_167_625164
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625164]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625161
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625162]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625164]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625162]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625155]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625153]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_625215
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625215
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625215
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625215
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625215
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625215
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625223
                                                                    (lam lookup_lst_180_625224
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625224]
                                                                    [(lam lookup_head_p_182_625226
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625226]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625223
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625224]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625232
                                                                    (lam lookup_lst_165_625233
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625233]
                                                                    [(lam lookup_head_p_167_625235
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625235]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625232
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625233]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625235]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625233]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625226]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625224]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625276
                                                                    (lam lookup_lst_180_625277
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625277]
                                                                    [(lam lookup_head_p_182_625279
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625279]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625276
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625277]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625285
                                                                    (lam lookup_lst_165_625286
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625286]
                                                                    [(lam lookup_head_p_167_625288
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625288]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625285
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625286]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625288]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625286]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625279]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625277]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625329
                                                                    (lam lookup_lst_180_625330
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625330]
                                                                    [(lam lookup_head_p_182_625332
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625332]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625329
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625330]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625338
                                                                    (lam lookup_lst_165_625339
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625339]
                                                                    [(lam lookup_head_p_167_625341
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625341]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625338
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625339]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625341]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625339]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625332]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625330]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625382
                                                                    (lam lookup_lst_180_625383
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625383]
                                                                    [(lam lookup_head_p_182_625385
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625385]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625382
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625383]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625391
                                                                    (lam lookup_lst_165_625392
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625392]
                                                                    [(lam lookup_head_p_167_625394
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625394]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625391
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625392]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625394]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625392]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625385]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625383]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625435
                                                                    (lam lookup_lst_180_625436
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625436]
                                                                    [(lam lookup_head_p_182_625438
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625438]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625435
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625436]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625444
                                                                    (lam lookup_lst_165_625445
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625445]
                                                                    [(lam lookup_head_p_167_625447
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625447]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625444
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625445]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625447]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625445]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625438]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625436]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 2)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_tailList_627013
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_81_625505
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_625505
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_625505
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_625505
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_625505
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_81_625505
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_625512
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625512
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625512
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625512
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625512
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625512
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625520
                                                                    (lam lookup_lst_180_625521
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625521]
                                                                    [(lam lookup_head_p_182_625523
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625523]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625520
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625521]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625529
                                                                    (lam lookup_lst_165_625530
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625530]
                                                                    [(lam lookup_head_p_167_625532
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625532]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625529
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625530]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625532]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625530]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625523]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625521]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625573
                                                                    (lam lookup_lst_180_625574
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625574]
                                                                    [(lam lookup_head_p_182_625576
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625576]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625573
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625574]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625582
                                                                    (lam lookup_lst_165_625583
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625583]
                                                                    [(lam lookup_head_p_167_625585
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625585]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625582
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625583]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625585]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625583]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625576]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625574]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625626
                                                                    (lam lookup_lst_180_625627
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625627]
                                                                    [(lam lookup_head_p_182_625629
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625629]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625626
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625627]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625635
                                                                    (lam lookup_lst_165_625636
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625636]
                                                                    [(lam lookup_head_p_167_625638
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625638]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625635
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625636]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625638]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625636]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625629]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625627]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625679
                                                                    (lam lookup_lst_180_625680
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625680]
                                                                    [(lam lookup_head_p_182_625682
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625682]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625679
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625680]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625688
                                                                    (lam lookup_lst_165_625689
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625689]
                                                                    [(lam lookup_head_p_167_625691
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625691]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625688
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625689]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625691]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625689]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625682]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625680]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625732
                                                                    (lam lookup_lst_180_625733
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625733]
                                                                    [(lam lookup_head_p_182_625735
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625735]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625732
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625733]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625741
                                                                    (lam lookup_lst_165_625742
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625742]
                                                                    [(lam lookup_head_p_167_625744
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625744]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625741
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625742]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625744]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625742]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625735]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625733]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_625795
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625795
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625795
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625795
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625795
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_625795
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625803
                                                                    (lam lookup_lst_180_625804
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625804]
                                                                    [(lam lookup_head_p_182_625806
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625806]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625803
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625804]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625812
                                                                    (lam lookup_lst_165_625813
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625813]
                                                                    [(lam lookup_head_p_167_625815
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625815]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625812
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625813]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625815]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625813]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625806]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625804]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625856
                                                                    (lam lookup_lst_180_625857
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625857]
                                                                    [(lam lookup_head_p_182_625859
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625859]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625856
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625857]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625865
                                                                    (lam lookup_lst_165_625866
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625866]
                                                                    [(lam lookup_head_p_167_625868
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625868]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625865
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625866]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625868]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625866]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625859]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625857]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625909
                                                                    (lam lookup_lst_180_625910
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625910]
                                                                    [(lam lookup_head_p_182_625912
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625912]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625909
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625910]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625918
                                                                    (lam lookup_lst_165_625919
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625919]
                                                                    [(lam lookup_head_p_167_625921
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625921]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625918
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625919]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625921]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625919]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625912]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625910]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_625962
                                                                    (lam lookup_lst_180_625963
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_625963]
                                                                    [(lam lookup_head_p_182_625965
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_625965]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_625962
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_625963]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_625971
                                                                    (lam lookup_lst_165_625972
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_625972]
                                                                    [(lam lookup_head_p_167_625974
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_625974]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_625971
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_625972]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_625974]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_625972]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_625965]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_625963]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626015
                                                                    (lam lookup_lst_180_626016
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626016]
                                                                    [(lam lookup_head_p_182_626018
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626018]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626015
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626016]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626024
                                                                    (lam lookup_lst_165_626025
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626025]
                                                                    [(lam lookup_head_p_167_626027
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626027]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626024
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626025]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626027]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626025]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626018]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626016]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_626078
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626078
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626078
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626078
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626078
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626078
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626086
                                                                    (lam lookup_lst_180_626087
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626087]
                                                                    [(lam lookup_head_p_182_626089
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626089]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626086
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626087]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626095
                                                                    (lam lookup_lst_165_626096
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626096]
                                                                    [(lam lookup_head_p_167_626098
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626098]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626095
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626096]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626098]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626096]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626089]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626087]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626139
                                                                    (lam lookup_lst_180_626140
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626140]
                                                                    [(lam lookup_head_p_182_626142
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626142]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626139
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626140]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626148
                                                                    (lam lookup_lst_165_626149
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626149]
                                                                    [(lam lookup_head_p_167_626151
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626151]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626148
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626149]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626151]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626149]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626142]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626140]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626192
                                                                    (lam lookup_lst_180_626193
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626193]
                                                                    [(lam lookup_head_p_182_626195
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626195]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626192
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626193]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626201
                                                                    (lam lookup_lst_165_626202
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626202]
                                                                    [(lam lookup_head_p_167_626204
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626204]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626201
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626202]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626204]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626202]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626195]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626193]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626245
                                                                    (lam lookup_lst_180_626246
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626246]
                                                                    [(lam lookup_head_p_182_626248
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626248]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626245
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626246]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626254
                                                                    (lam lookup_lst_165_626255
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626255]
                                                                    [(lam lookup_head_p_167_626257
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626257]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626254
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626255]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626257]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626255]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626248]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626246]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626298
                                                                    (lam lookup_lst_180_626299
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626299]
                                                                    [(lam lookup_head_p_182_626301
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626301]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626298
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626299]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626307
                                                                    (lam lookup_lst_165_626308
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626308]
                                                                    [(lam lookup_head_p_167_626310
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626310]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626307
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626308]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626310]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626308]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626301]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626299]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_626361
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626361
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626361
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626361
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626361
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626361
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626369
                                                                    (lam lookup_lst_180_626370
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626370]
                                                                    [(lam lookup_head_p_182_626372
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626372]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626369
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626370]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626378
                                                                    (lam lookup_lst_165_626379
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626379]
                                                                    [(lam lookup_head_p_167_626381
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626381]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626378
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626379]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626381]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626379]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626372]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626370]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626422
                                                                    (lam lookup_lst_180_626423
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626423]
                                                                    [(lam lookup_head_p_182_626425
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626425]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626422
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626423]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626431
                                                                    (lam lookup_lst_165_626432
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626432]
                                                                    [(lam lookup_head_p_167_626434
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626434]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626431
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626432]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626434]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626432]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626425]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626423]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626475
                                                                    (lam lookup_lst_180_626476
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626476]
                                                                    [(lam lookup_head_p_182_626478
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626478]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626475
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626476]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626484
                                                                    (lam lookup_lst_165_626485
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626485]
                                                                    [(lam lookup_head_p_167_626487
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626487]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626484
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626485]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626487]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626485]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626478]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626476]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626528
                                                                    (lam lookup_lst_180_626529
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626529]
                                                                    [(lam lookup_head_p_182_626531
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626531]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626528
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626529]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626537
                                                                    (lam lookup_lst_165_626538
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626538]
                                                                    [(lam lookup_head_p_167_626540
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626540]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626537
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626538]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626540]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626538]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626531]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626529]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626581
                                                                    (lam lookup_lst_180_626582
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626582]
                                                                    [(lam lookup_head_p_182_626584
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626584]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626581
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626582]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626590
                                                                    (lam lookup_lst_165_626591
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626591]
                                                                    [(lam lookup_head_p_167_626593
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626593]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626590
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626591]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626593]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626591]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626584]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626582]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_LOOKUP_IDX_uw_114_626644
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626644
                                                                    (con integer 0)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626644
                                                                    (con integer 1)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626644
                                                                    (con integer 2)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626644
                                                                    (con integer 3)]
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_LOOKUP_IDX_uw_114_626644
                                                                    (con integer 4)]
                                                                    (error)
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03ff8adab52623bcb2717fc71d7edc6f55e98396e6c234dff01f307a12b2af1c99)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626652
                                                                    (lam lookup_lst_180_626653
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626653]
                                                                    [(lam lookup_head_p_182_626655
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626655]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626652
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626653]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626661
                                                                    (lam lookup_lst_165_626662
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626662]
                                                                    [(lam lookup_head_p_167_626664
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626664]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626661
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626662]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626664]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626662]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626655]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626653]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #031d16453b3ab3132acb0a5bc16cc49690d819a585267915cd5a064e2a0ad40599)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626705
                                                                    (lam lookup_lst_180_626706
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626706]
                                                                    [(lam lookup_head_p_182_626708
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626708]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626705
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626706]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626714
                                                                    (lam lookup_lst_165_626715
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626715]
                                                                    [(lam lookup_head_p_167_626717
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626717]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626714
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626715]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626717]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626715]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626708]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626706]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #036360e856310ce5d294e8be33fc807077dc56ac80d95d9cd4ddbd21325eff73f7)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626758
                                                                    (lam lookup_lst_180_626759
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626759]
                                                                    [(lam lookup_head_p_182_626761
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626761]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626758
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626759]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626767
                                                                    (lam lookup_lst_165_626768
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626768]
                                                                    [(lam lookup_head_p_167_626770
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626770]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626767
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626768]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626770]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626768]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626761]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626759]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #034f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626811
                                                                    (lam lookup_lst_180_626812
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626812]
                                                                    [(lam lookup_head_p_182_626814
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626814]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626811
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626812]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626820
                                                                    (lam lookup_lst_165_626821
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626821]
                                                                    [(lam lookup_head_p_167_626823
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626823]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626820
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626821]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626823]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626821]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626814]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626812]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))]))
                                                                    (force
                                                                    [f_ifThenElse_627011
                                                                    (case
                                                                    [(builtin verifyEcdsaSecp256k1Signature)
                                                                    (con bytestring #03a92c9b7cac68758de5783ed8e5123598e4ad137091e42987d3bad8a08e35bf3d)
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [(builtin unBData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 5)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_626947
                                                                    (lam lookup_self_179_626864
                                                                    (lam lookup_lst_180_626865
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_180_626865]
                                                                    [(lam lookup_head_p_182_626867
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_182_626867]
                                                                    VAA_NULLIFIER_POLICY_619676]
                                                                    [lookup_self_179_626864
                                                                    [f_tailList_627013
                                                                    lookup_lst_180_626865]]
                                                                    [Z_626947
                                                                    (lam lookup_self_164_626873
                                                                    (lam lookup_lst_165_626874
                                                                    (case
                                                                    [f_nullList_627014
                                                                    lookup_lst_165_626874]
                                                                    [(lam lookup_head_p_167_626876
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_627016
                                                                    lookup_head_p_167_626876]
                                                                    [f_headList_627012
                                                                    link_fields_cached_vaa_redeemer_47_619781]]
                                                                    [lookup_self_164_626873
                                                                    [f_tailList_627013
                                                                    lookup_lst_165_626874]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_167_626876]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_165_626874]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_627017
                                                                    lookup_head_p_182_626867]]]))
                                                                    [f_headList_627012
                                                                    lookup_lst_180_626865]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 3)
                                                                    v3_txinfo_fields_619710]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 4)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    [f_dropList_627015
                                                                    (con integer 2)
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]]])])))
                                                                    [(builtin unIData)
                                                                    [f_headList_627012
                                                                    [f_tailList_627013
                                                                    link_fields_cached_vaa_redeemer_47_619781]]]])
                                                                    [f_sndPair_627017
                                                                    [(builtin unConstrData)
                                                                    VAA_REDEEMER_619694]]])])))
                                                                    [f_headList_627012
                                                                    v3_md_fields_619774]])
                                                                    pv11_list_t_626964]))
                                                                    (error)))
                                                                    pv11_pair_b_626954])))))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_619761]])))
                                                                    pv11_list_h_626967])
                                                                    pv11_list_t_626968]))
                                                                    (error)))
                                                                    [f_headList_627012
                                                                    v3_si_fields_619755]])
                                                                    pv11_list_t_626970]))
                                                                    (error)))
                                                                    pv11_pair_b_626956])))))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_619697]]))))
                                                                    (error)))
                                                                    pv11_list_t_626974]))
                                                                    (error)))
                                                                    pv11_list_t_626976]))
                                                                    (error)))
                                                                    pv11_list_t_626978]))
                                                                    (error)))
                                                                    pv11_list_t_626980]))
                                                                    (error)))
                                                                    pv11_list_t_626982]))
                                                                    (error)))
                                                                    pv11_list_t_626984]))
                                                                    (error)))
                                                                    pv11_list_t_626986]))
                                                                    (error)))
                                                                    pv11_list_t_626988]))
                                                                    (error)))
                                                                    pv11_list_t_626990]))
                                                                    (error)))
                                                                    pv11_list_t_626992]))
                                                                    (error)))
                                                                    pv11_list_t_626994]))
                                                                    (error)))
                                                                    pv11_list_t_626996]))
                                                                    (error)))
                                                                    pv11_list_t_626998]))
                                                                    (error)))
                                                                    pv11_list_t_627000]))
                                                                    (error)))
                                                                    pv11_list_t_627002]))
                                                                    (error)))
                                                                    pv11_pair_b_626958])))))
                                                                    [(builtin unConstrData)
                                                                    VAA_TRANSACTION_619691]])))
                                                                    pv11_list_h_627005])
                                                                    pv11_list_t_627006]))
                                                                    (error)))
                                                                    pv11_list_h_627007])
                                                                    pv11_list_t_627008]))
                                                              (error)))
                                                           pv11_list_h_627009])
                                                        pv11_list_t_627010]))
                                                  (error)))
                                               pv11_pair_b_626960])))))
                                    [(builtin unConstrData) ctx_0]])
                                 [(builtin bData)
                                   (con bytestring #facadefacadefacadefacadefacadefacadefacadefacadefacadefa)]])))
                          (lam f_626948
                            [(lam x_626949
                               [f_626948
                                 (lam v_626950 [x_626949 x_626949 v_626950])])
                              (lam x_626951
                                [f_626948
                                  (lam v_626952 [x_626951 x_626951 v_626952])])])])
                       (lam VAA_REDEEMER_627019
                         [(builtin unIData)
                           [f_headList_627012
                             [f_tailList_627013
                               [f_dropList_627015
                                 (con integer 2)
                                 [f_sndPair_627017
                                   [(builtin unConstrData) VAA_REDEEMER_627019]]]]]])])
                    (force (force (builtin sndPair)))])
                 (force (force (builtin fstPair)))])
              (force (builtin dropList))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])