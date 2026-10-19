(program 1.1.0
[(lam f_ifThenElse_19221
   [(lam f_headList_19222
      [(lam f_tailList_19223
         [(lam f_nullList_19224
            [(lam f_fstPair_19225
               [(lam f_sndPair_19226
                  [(lam Z_19215
                     (lam ctx_0
                       (force
                         [f_ifThenElse_19221
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_18936 (con integer 0))
                               (lam choose_data_case_18935 (con integer 1))
                               (lam choose_data_case_18934 (con integer 2))
                               (lam choose_data_case_18933 (con integer 3))
                               (lam choose_data_case_18932 (con integer 4))
                               (lam choose_data_case_18931 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_18939
                                (force
                                  [f_ifThenElse_19221
                                    [(builtin equalsInteger)
                                      [f_fstPair_19225 v3_ctx_pair_18939]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_18942
                                         (force
                                           [f_ifThenElse_19221
                                             [f_nullList_19224
                                               v3_ctx_fields_18942]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_355_18944
                                                  [(lam D_TRANSACTION_18945
                                                     (force
                                                       [f_ifThenElse_19221
                                                         [f_nullList_19224
                                                           v3_shape_tail_355_18944]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_357_18947
                                                              [(lam D_REDEEMER_18948
                                                                 (force
                                                                   [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_357_18947]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_359_18950
                                                                    [(lam SCRIPT_INFO_18951
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_359_18950]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_18945
                                                                    (lam choose_data_case_18958
                                                                    (con integer 0))
                                                                    (lam choose_data_case_18957
                                                                    (con integer 1))
                                                                    (lam choose_data_case_18956
                                                                    (con integer 2))
                                                                    (lam choose_data_case_18955
                                                                    (con integer 3))
                                                                    (lam choose_data_case_18954
                                                                    (con integer 4))
                                                                    (lam choose_data_case_18953
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_18961
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_19225
                                                                    v3_txinfo_pair_18961]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_18964
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_txinfo_fields_18964]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_280_18966
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_280_18966]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_282_18968
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_282_18968]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_284_18970
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_284_18970]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_286_18972
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_286_18972]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_288_18974
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_288_18974]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_290_18976
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_290_18976]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_292_18978
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_292_18978]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_294_18980
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_294_18980]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_296_18982
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_296_18982]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_298_18984
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_298_18984]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_300_18986
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_300_18986]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_302_18988
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_302_18988]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_304_18990
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_304_18990]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_306_18992
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_306_18992]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_308_18994
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_308_18994]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_308_18994]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_18951
                                                                    (lam choose_data_case_19003
                                                                    (con integer 0))
                                                                    (lam choose_data_case_19002
                                                                    (con integer 1))
                                                                    (lam choose_data_case_19001
                                                                    (con integer 2))
                                                                    (lam choose_data_case_19000
                                                                    (con integer 3))
                                                                    (lam choose_data_case_18999
                                                                    (con integer 4))
                                                                    (lam choose_data_case_18998
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_19006
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_19225
                                                                    v3_si_pair_19006]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_19009
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_si_fields_19009]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_259_19011
                                                                    [(lam CURRENT_SPENDING_UTXO_19012
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_259_19011]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_261_19014
                                                                    [(lam v3_maybeDatum_19015
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_261_19014]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_19015
                                                                    (lam choose_data_case_19022
                                                                    (con integer 0))
                                                                    (lam choose_data_case_19021
                                                                    (con integer 1))
                                                                    (lam choose_data_case_19020
                                                                    (con integer 2))
                                                                    (lam choose_data_case_19019
                                                                    (con integer 3))
                                                                    (lam choose_data_case_19018
                                                                    (con integer 4))
                                                                    (lam choose_data_case_19017
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_19025
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_19225
                                                                    v3_md_pair_19025]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_19028
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_md_fields_19028]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_243_19030
                                                                    [(lam D_DATUM_19031
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    v3_shape_tail_243_19030]
                                                                    (delay
                                                                    [(lam voa_cached_outer_1_19044
                                                                    [(lam WS_AMOUNT_A1_19077
                                                                    [(lam WS_AMOUNT_A2_19110
                                                                    [(lam WS_AMOUNT_B1_19143
                                                                    [(lam WS_AMOUNT_XX_19176
                                                                    [(lam WS_AMOUNT_AX_19209
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_A1_19077
                                                                    (con integer 100)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_A2_19110
                                                                    (con integer 50)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_B1_19143
                                                                    (con integer 7)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_XX_19176
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_AX_19209
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [Z_19215
                                                                    (lam lookup_self_209_19177
                                                                    (lam lookup_lst_210_19178
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    lookup_lst_210_19178]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_212_19180
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_19225
                                                                    lookup_head_p_212_19180]
                                                                    [(builtin bData)
                                                                    (con bytestring #4141)]]
                                                                    (delay
                                                                    [Z_19215
                                                                    (lam lookup_self_194_19187
                                                                    (lam lookup_lst_195_19188
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    lookup_lst_195_19188]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_197_19190
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_19225
                                                                    lookup_head_p_197_19190]
                                                                    [(builtin bData)
                                                                    (con bytestring #5151)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_19226
                                                                    lookup_head_p_197_19190]])
                                                                    (delay
                                                                    [lookup_self_194_19187
                                                                    [f_tailList_19223
                                                                    lookup_lst_195_19188]])]))
                                                                    [f_headList_19222
                                                                    lookup_lst_195_19188]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_19226
                                                                    lookup_head_p_212_19180]]])
                                                                    (delay
                                                                    [lookup_self_209_19177
                                                                    [f_tailList_19223
                                                                    lookup_lst_210_19178]])]))
                                                                    [f_headList_19222
                                                                    lookup_lst_210_19178]])])))
                                                                    voa_cached_outer_1_19044]])
                                                                    [Z_19215
                                                                    (lam lookup_self_170_19144
                                                                    (lam lookup_lst_171_19145
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    lookup_lst_171_19145]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_173_19147
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_19225
                                                                    lookup_head_p_173_19147]
                                                                    [(builtin bData)
                                                                    (con bytestring #5a5a)]]
                                                                    (delay
                                                                    [Z_19215
                                                                    (lam lookup_self_155_19154
                                                                    (lam lookup_lst_156_19155
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    lookup_lst_156_19155]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_158_19157
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_19225
                                                                    lookup_head_p_158_19157]
                                                                    [(builtin bData)
                                                                    (con bytestring #5151)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_19226
                                                                    lookup_head_p_158_19157]])
                                                                    (delay
                                                                    [lookup_self_155_19154
                                                                    [f_tailList_19223
                                                                    lookup_lst_156_19155]])]))
                                                                    [f_headList_19222
                                                                    lookup_lst_156_19155]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_19226
                                                                    lookup_head_p_173_19147]]])
                                                                    (delay
                                                                    [lookup_self_170_19144
                                                                    [f_tailList_19223
                                                                    lookup_lst_171_19145]])]))
                                                                    [f_headList_19222
                                                                    lookup_lst_171_19145]])])))
                                                                    voa_cached_outer_1_19044]])
                                                                    [Z_19215
                                                                    (lam lookup_self_131_19111
                                                                    (lam lookup_lst_132_19112
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    lookup_lst_132_19112]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_134_19114
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_19225
                                                                    lookup_head_p_134_19114]
                                                                    [(builtin bData)
                                                                    (con bytestring #4242)]]
                                                                    (delay
                                                                    [Z_19215
                                                                    (lam lookup_self_116_19121
                                                                    (lam lookup_lst_117_19122
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    lookup_lst_117_19122]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_119_19124
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_19225
                                                                    lookup_head_p_119_19124]
                                                                    [(builtin bData)
                                                                    (con bytestring #4d31)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_19226
                                                                    lookup_head_p_119_19124]])
                                                                    (delay
                                                                    [lookup_self_116_19121
                                                                    [f_tailList_19223
                                                                    lookup_lst_117_19122]])]))
                                                                    [f_headList_19222
                                                                    lookup_lst_117_19122]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_19226
                                                                    lookup_head_p_134_19114]]])
                                                                    (delay
                                                                    [lookup_self_131_19111
                                                                    [f_tailList_19223
                                                                    lookup_lst_132_19112]])]))
                                                                    [f_headList_19222
                                                                    lookup_lst_132_19112]])])))
                                                                    voa_cached_outer_1_19044]])
                                                                    [Z_19215
                                                                    (lam lookup_self_92_19078
                                                                    (lam lookup_lst_93_19079
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    lookup_lst_93_19079]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_95_19081
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_19225
                                                                    lookup_head_p_95_19081]
                                                                    [(builtin bData)
                                                                    (con bytestring #4141)]]
                                                                    (delay
                                                                    [Z_19215
                                                                    (lam lookup_self_77_19088
                                                                    (lam lookup_lst_78_19089
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    lookup_lst_78_19089]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_80_19091
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_19225
                                                                    lookup_head_p_80_19091]
                                                                    [(builtin bData)
                                                                    (con bytestring #4e32)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_19226
                                                                    lookup_head_p_80_19091]])
                                                                    (delay
                                                                    [lookup_self_77_19088
                                                                    [f_tailList_19223
                                                                    lookup_lst_78_19089]])]))
                                                                    [f_headList_19222
                                                                    lookup_lst_78_19089]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_19226
                                                                    lookup_head_p_95_19081]]])
                                                                    (delay
                                                                    [lookup_self_92_19078
                                                                    [f_tailList_19223
                                                                    lookup_lst_93_19079]])]))
                                                                    [f_headList_19222
                                                                    lookup_lst_93_19079]])])))
                                                                    voa_cached_outer_1_19044]])
                                                                    [Z_19215
                                                                    (lam lookup_self_53_19045
                                                                    (lam lookup_lst_54_19046
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    lookup_lst_54_19046]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_56_19048
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_19225
                                                                    lookup_head_p_56_19048]
                                                                    [(builtin bData)
                                                                    (con bytestring #4141)]]
                                                                    (delay
                                                                    [Z_19215
                                                                    (lam lookup_self_38_19055
                                                                    (lam lookup_lst_39_19056
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [f_nullList_19224
                                                                    lookup_lst_39_19056]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_41_19058
                                                                    (force
                                                                    [f_ifThenElse_19221
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_19225
                                                                    lookup_head_p_41_19058]
                                                                    [(builtin bData)
                                                                    (con bytestring #4e31)]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_19226
                                                                    lookup_head_p_41_19058]])
                                                                    (delay
                                                                    [lookup_self_38_19055
                                                                    [f_tailList_19223
                                                                    lookup_lst_39_19056]])]))
                                                                    [f_headList_19222
                                                                    lookup_lst_39_19056]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_19226
                                                                    lookup_head_p_56_19048]]])
                                                                    (delay
                                                                    [lookup_self_53_19045
                                                                    [f_tailList_19223
                                                                    lookup_lst_54_19046]])]))
                                                                    [f_headList_19222
                                                                    lookup_lst_54_19046]])])))
                                                                    voa_cached_outer_1_19044]])
                                                                    [(builtin unMapData)
                                                                    [f_headList_19222
                                                                    [f_tailList_19223
                                                                    [f_sndPair_19226
                                                                    [(builtin unConstrData)
                                                                    [f_headList_19222
                                                                    [(builtin unListData)
                                                                    [f_headList_19222
                                                                    [f_tailList_19223
                                                                    [f_tailList_19223
                                                                    v3_txinfo_fields_18964]]]]]]]]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_19222
                                                                    v3_md_fields_19028]])
                                                                    [f_tailList_19223
                                                                    v3_md_fields_19028]])]))
                                                                    [f_sndPair_19226
                                                                    v3_md_pair_19025]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_19015]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_19222
                                                                    v3_shape_tail_259_19011]])
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_259_19011]])]))
                                                                    [f_headList_19222
                                                                    v3_si_fields_19009]])
                                                                    [f_tailList_19223
                                                                    v3_si_fields_19009]])]))
                                                                    [f_sndPair_19226
                                                                    v3_si_pair_19006]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_18951]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_306_18992]])]))
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_304_18990]])]))
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_302_18988]])]))
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_300_18986]])]))
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_298_18984]])]))
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_296_18982]])]))
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_294_18980]])]))
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_292_18978]])]))
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_290_18976]])]))
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_288_18974]])]))
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_286_18972]])]))
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_284_18970]])]))
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_282_18968]])]))
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_280_18966]])]))
                                                                    [f_tailList_19223
                                                                    v3_txinfo_fields_18964]])]))
                                                                    [f_sndPair_19226
                                                                    v3_txinfo_pair_18961]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_18945]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_19222
                                                                    v3_shape_tail_357_18947]])
                                                                    [f_tailList_19223
                                                                    v3_shape_tail_357_18947]])]))
                                                                [f_headList_19222
                                                                  v3_shape_tail_355_18944]])
                                                             [f_tailList_19223
                                                               v3_shape_tail_355_18944]])]))
                                                    [f_headList_19222
                                                      v3_ctx_fields_18942]])
                                                 [f_tailList_19223
                                                   v3_ctx_fields_18942]])]))
                                        [f_sndPair_19226 v3_ctx_pair_18939]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_19216
                      [(lam x_19217
                         [f_19216 (lam v_19218 [x_19217 x_19217 v_19218])])
                        (lam x_19219
                          [f_19216 (lam v_19220 [x_19219 x_19219 v_19220])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])