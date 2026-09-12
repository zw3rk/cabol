(program 1.1.0
(lam ctx_0
  [(lam v3_ctx_pair_4904
     [(lam v3_ctx_tag_4905
        [(lam v3_shape_tag_equal_140_4906
           (force
             [(force (builtin ifThenElse))
               v3_shape_tag_equal_140_4906
               (delay
                 [(lam v3_ctx_fields_4907
                    [(lam v3_shape_tail_129_4908
                       [(lam MULTISIG_TRANSACTION_4909
                          [(lam v3_shape_tail_130_4910
                             [(lam v3_shape_tail_131_4912
                                [(lam SCRIPT_INFO_4913
                                   [(lam v3_shape_is_null_132_4914
                                      (force
                                        [(force (builtin ifThenElse))
                                          v3_shape_is_null_132_4914
                                          (delay
                                            [(lam v3_txinfo_pair_4915
                                               [(lam v3_txinfo_tag_4916
                                                  [(lam v3_shape_tag_equal_124_4917
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         v3_shape_tag_equal_124_4917
                                                         (delay
                                                           [(lam v3_txinfo_fields_4918
                                                              [(lam v3_shape_tail_90_4919
                                                                 [(lam v3_shape_tail_91_4920
                                                                    [(lam v3_shape_tail_92_4921
                                                                    [(lam v3_shape_tail_93_4922
                                                                    [(lam v3_shape_tail_94_4923
                                                                    [(lam v3_shape_tail_95_4924
                                                                    [(lam v3_shape_tail_96_4925
                                                                    [(lam v3_shape_tail_97_4926
                                                                    [(lam v3_shape_tail_98_4927
                                                                    [(lam v3_shape_tail_99_4928
                                                                    [(lam v3_shape_tail_100_4929
                                                                    [(lam v3_shape_tail_101_4930
                                                                    [(lam v3_shape_tail_102_4931
                                                                    [(lam v3_shape_tail_103_4932
                                                                    [(lam v3_shape_tail_104_4933
                                                                    [(lam v3_shape_tail_105_4934
                                                                    [(lam v3_shape_is_null_106_4935
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_106_4935
                                                                    (delay
                                                                    [(lam v3_si_pair_4936
                                                                    [(lam v3_si_tag_4937
                                                                    [(lam v3_shape_tag_equal_85_4938
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_85_4938
                                                                    (delay
                                                                    [(lam v3_si_fields_4939
                                                                    [(lam v3_shape_tail_77_4940
                                                                    [(lam v3_shape_tail_78_4942
                                                                    [(lam v3_maybeDatum_4943
                                                                    [(lam v3_shape_is_null_79_4944
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_79_4944
                                                                    (delay
                                                                    [(lam v3_md_pair_4945
                                                                    [(lam v3_md_tag_4946
                                                                    [(lam v3_shape_tag_equal_72_4947
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_72_4947
                                                                    (delay
                                                                    [(lam v3_md_fields_4948
                                                                    [(lam v3_shape_tail_67_4949
                                                                    [(lam MULTISIG_DATUM_4950
                                                                    [(lam v3_shape_is_null_68_4951
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_68_4951
                                                                    (delay
                                                                    [(lam loop_5_5017
                                                                    [loop_5_5017
                                                                    (con integer 1)
                                                                    (con integer 0)])
                                                                    [(lam f_5012
                                                                    [(lam x_5015
                                                                    [f_5012
                                                                    (lam v_5016
                                                                    [x_5015
                                                                    x_5015
                                                                    v_5016])])
                                                                    (lam x_5013
                                                                    [f_5012
                                                                    (lam v_5014
                                                                    [x_5013
                                                                    x_5013
                                                                    v_5014])])])
                                                                    (lam self_4952
                                                                    (lam WS_SIGNER_INDEX_4953
                                                                    (lam WS_SIGNATURE_COUNT_4954
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 3)
                                                                    WS_SIGNER_INDEX_4953]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    WS_SIGNATURE_COUNT_4954
                                                                    (con integer 2)]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam pair_60_4960
                                                                    [(lam txfields_42_4961
                                                                    [(lam tl_43_4962
                                                                    [(lam tl_44_4963
                                                                    [(lam tl_45_4964
                                                                    [(lam tl_46_4965
                                                                    [(lam tl_47_4966
                                                                    [(lam tl_48_4967
                                                                    [(lam tl_49_4968
                                                                    [(lam tl_50_4969
                                                                    [(lam fld_39_4970
                                                                    [(lam fld_list_40_4971
                                                                    [(lam check_contains_27_4994
                                                                    [check_contains_27_4994
                                                                    fld_list_40_4971
                                                                    [(lam idx_find_12_5007
                                                                    [(lam fnd_zi_24_5008
                                                                    [idx_find_12_5007
                                                                    [(builtin unListData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_DATUM_4950]]]]
                                                                    fnd_zi_24_5008])
                                                                    [(builtin subtractInteger)
                                                                    WS_SIGNER_INDEX_4953
                                                                    (con integer 1)]])
                                                                    [(lam f_5002
                                                                    [(lam x_5005
                                                                    [f_5002
                                                                    (lam v_5006
                                                                    [x_5005
                                                                    x_5005
                                                                    v_5006])])
                                                                    (lam x_5003
                                                                    [f_5002
                                                                    (lam v_5004
                                                                    [x_5003
                                                                    x_5003
                                                                    v_5004])])])
                                                                    (lam self_4995
                                                                    (lam fnd_lst_13_4996
                                                                    (lam fnd_idx_14_4997
                                                                    [(lam fnd_iz_15_4998
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    fnd_iz_15_4998
                                                                    (delay
                                                                    [(force
                                                                    (builtin headList))
                                                                    fnd_lst_13_4996])
                                                                    (delay
                                                                    [(lam fnd_t_16_4999
                                                                    [(lam fnd_dec_17_5000
                                                                    [self_4995
                                                                    fnd_t_16_4999
                                                                    fnd_dec_17_5000])
                                                                    [(builtin subtractInteger)
                                                                    fnd_idx_14_4997
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    fnd_lst_13_4996]])]))
                                                                    [(builtin equalsInteger)
                                                                    fnd_idx_14_4997
                                                                    (con integer 0)]])))]]])
                                                                    [(lam f_4989
                                                                    [(lam x_4992
                                                                    [f_4989
                                                                    (lam v_4993
                                                                    [x_4992
                                                                    x_4992
                                                                    v_4993])])
                                                                    (lam x_4990
                                                                    [f_4989
                                                                    (lam v_4991
                                                                    [x_4990
                                                                    x_4990
                                                                    v_4991])])])
                                                                    (lam self_4972
                                                                    (lam lst_28_4973
                                                                    (lam item_29_4974
                                                                    [(lam is_null_35_4984
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsInteger)
                                                                    is_null_35_4984
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    [(lam head_36_4985
                                                                    [(lam is_eq_37_4986
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    is_eq_37_4986
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [(lam tail_38_4987
                                                                    [self_4972
                                                                    tail_38_4987
                                                                    item_29_4974])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_28_4973]])]))
                                                                    [(builtin equalsData)
                                                                    head_36_4985
                                                                    item_29_4974]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    lst_28_4973]])]))
                                                                    [(lam f_4978
                                                                    [(lam x_4981
                                                                    [f_4978
                                                                    (lam v_4982
                                                                    [x_4981
                                                                    x_4981
                                                                    v_4982])])
                                                                    (lam x_4979
                                                                    [f_4978
                                                                    (lam v_4980
                                                                    [x_4979
                                                                    x_4979
                                                                    v_4980])])])
                                                                    (lam length_rec_4975
                                                                    (lam lst_4976
                                                                    (lam acc_4977
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_4976]
                                                                    (delay
                                                                    acc_4977)
                                                                    (delay
                                                                    [length_rec_4975
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_4976]
                                                                    [(builtin addInteger)
                                                                    acc_4977
                                                                    (con integer 1)]])]))))
                                                                    lst_28_4973
                                                                    (con integer 0)]])))]])
                                                                    [(builtin unListData)
                                                                    fld_39_4970]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    tl_50_4969]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_49_4968]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_48_4967]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_47_4966]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_46_4965]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_45_4964]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_44_4963]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    tl_43_4962]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    txfields_42_4961]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    pair_60_4960]])
                                                                    [(builtin unConstrData)
                                                                    MULTISIG_TRANSACTION_4909]]
                                                                    (delay
                                                                    [(lam add_result_64_4957
                                                                    [(lam WS_SIGNER_INDEX_4959
                                                                    [self_4952
                                                                    WS_SIGNER_INDEX_4959
                                                                    add_result_64_4957])
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_INDEX_4953
                                                                    (con integer 1)]])
                                                                    [(builtin addInteger)
                                                                    WS_SIGNATURE_COUNT_4954
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [(lam WS_SIGNER_INDEX_4956
                                                                    [self_4952
                                                                    WS_SIGNER_INDEX_4956
                                                                    WS_SIGNATURE_COUNT_4954])
                                                                    [(builtin addInteger)
                                                                    WS_SIGNER_INDEX_4953
                                                                    (con integer 1)]])]))]))))]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_67_4949]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_md_fields_4948]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_md_fields_4948]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_md_pair_4945]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_md_tag_4946
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_md_pair_4945]])
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4943]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_78_4942]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_77_4940]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_77_4940]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_si_fields_4939]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_si_pair_4936]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_si_tag_4937
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_si_pair_4936]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4913]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_105_4934]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_104_4933]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_103_4932]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_102_4931]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_101_4930]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_100_4929]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_99_4928]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_98_4927]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_97_4926]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_96_4925]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_95_4924]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_94_4923]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_93_4922]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_92_4921]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_91_4920]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_90_4919]])
                                                                [(force
                                                                   (builtin tailList))
                                                                  v3_txinfo_fields_4918]])
                                                             [(force
                                                                (force
                                                                  (builtin sndPair)))
                                                               v3_txinfo_pair_4915]])
                                                         (delay (error))]))
                                                    [(builtin equalsInteger)
                                                      v3_txinfo_tag_4916
                                                      (con integer 0)]])
                                                 [(force
                                                    (force (builtin fstPair)))
                                                   v3_txinfo_pair_4915]])
                                              [(builtin unConstrData)
                                                MULTISIG_TRANSACTION_4909]])
                                          (delay (error))]))
                                     [(force (builtin nullList))
                                       v3_shape_tail_131_4912]])
                                  [(force (builtin headList))
                                    v3_shape_tail_130_4910]])
                               [(force (builtin tailList))
                                 v3_shape_tail_130_4910]])
                            [(force (builtin tailList)) v3_shape_tail_129_4908]])
                         [(force (builtin headList)) v3_ctx_fields_4907]])
                      [(force (builtin tailList)) v3_ctx_fields_4907]])
                   [(force (force (builtin sndPair))) v3_ctx_pair_4904]])
               (delay (error))]))
          [(builtin equalsInteger) v3_ctx_tag_4905 (con integer 0)]])
       [(force (force (builtin fstPair))) v3_ctx_pair_4904]])
    [(builtin unConstrData) ctx_0]]))