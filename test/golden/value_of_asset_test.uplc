(program 1.1.0
[(lam f_headList_18229
   [(lam f_tailList_18230
      [(lam f_nullList_18231
         [(lam f_chooseData_18232
            [(lam f_fstPair_18233
               [(lam f_sndPair_18234
                  [(lam factor_18235
                     [(lam Z_18195
                        (lam ctx_0
                          (case
                            [factor_18235 ctx_0]
                            (error)
                            (case
                              [(builtin unConstrData) ctx_0]
                              (lam pv11_pair_a_18209
                                (lam pv11_pair_b_18210
                                  (case
                                    [(builtin equalsInteger)
                                      pv11_pair_a_18209
                                      (con integer 0)]
                                    (error)
                                    (case
                                      pv11_pair_b_18210
                                      (lam pv11_list_h_18227
                                        (lam pv11_list_t_18228
                                          (case
                                            pv11_list_t_18228
                                            (lam pv11_list_h_18225
                                              (lam pv11_list_t_18226
                                                [(lam D_REDEEMER_17910
                                                   (case
                                                     pv11_list_t_18226
                                                     (lam pv11_list_h_18223
                                                       (lam pv11_list_t_18224
                                                         (case
                                                           pv11_list_t_18224
                                                           (lam pv11_list_h_18221
                                                             (lam pv11_list_t_18222
                                                               (error)))
                                                           (case
                                                             [factor_18235
                                                               pv11_list_h_18227]
                                                             (error)
                                                             (case
                                                               [(builtin unConstrData)
                                                                 pv11_list_h_18227]
                                                               (lam pv11_pair_a_18207
                                                                 (lam pv11_pair_b_18208
                                                                   (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_18207
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    [f_nullList_18231
                                                                    [f_tailList_18230
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 15)
                                                                    pv11_pair_b_18208]]]
                                                                    (error)
                                                                    (case
                                                                    [factor_18235
                                                                    pv11_list_h_18223]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_18223]
                                                                    (lam pv11_pair_a_18205
                                                                    (lam pv11_pair_b_18206
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_18205
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_18206
                                                                    (lam pv11_list_h_18219
                                                                    (lam pv11_list_t_18220
                                                                    (case
                                                                    pv11_list_t_18220
                                                                    (lam pv11_list_h_18217
                                                                    (lam pv11_list_t_18218
                                                                    (case
                                                                    pv11_list_t_18218
                                                                    (lam pv11_list_h_18215
                                                                    (lam pv11_list_t_18216
                                                                    (error)))
                                                                    (case
                                                                    [factor_18235
                                                                    pv11_list_h_18219]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_18219]
                                                                    (lam pv11_pair_a_18203
                                                                    (lam pv11_pair_b_18204
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_18203
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_274_17975
                                                                    [(lam v3_pay_txid_260_17976
                                                                    [(lam v3_shape_tail_275_17977
                                                                    [(lam v3_pay_idx_261_17978
                                                                    (case
                                                                    v3_shape_tail_275_17977
                                                                    (lam pv11_list_h_18213
                                                                    (lam pv11_list_t_18214
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_18232
                                                                    v3_pay_txid_260_17976
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_18232
                                                                    v3_pay_idx_261_17978
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_242_18012
                                                                    [(lam voa_cached_outer_1_18024
                                                                    [(lam WS_AMOUNT_A1_18057
                                                                    [(lam WS_AMOUNT_A2_18090
                                                                    [(lam WS_AMOUNT_B1_18123
                                                                    [(lam WS_AMOUNT_XX_18156
                                                                    [(lam WS_AMOUNT_AX_18189
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_A1_18057
                                                                    (con integer 100)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_A2_18090
                                                                    (con integer 50)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_B1_18123
                                                                    (con integer 7)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_XX_18156
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    WS_AMOUNT_AX_18189
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))))
                                                                    [Z_18195
                                                                    (lam lookup_self_209_18157
                                                                    (lam lookup_lst_210_18158
                                                                    (case
                                                                    [f_nullList_18231
                                                                    lookup_lst_210_18158]
                                                                    [(lam lookup_head_p_212_18160
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_18233
                                                                    lookup_head_p_212_18160]
                                                                    [(builtin bData)
                                                                    (con bytestring #4141)]]
                                                                    [lookup_self_209_18157
                                                                    [f_tailList_18230
                                                                    lookup_lst_210_18158]]
                                                                    [Z_18195
                                                                    (lam lookup_self_194_18167
                                                                    (lam lookup_lst_195_18168
                                                                    (case
                                                                    [f_nullList_18231
                                                                    lookup_lst_195_18168]
                                                                    [(lam lookup_head_p_197_18170
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_18233
                                                                    lookup_head_p_197_18170]
                                                                    [(builtin bData)
                                                                    (con bytestring #5151)]]
                                                                    [lookup_self_194_18167
                                                                    [f_tailList_18230
                                                                    lookup_lst_195_18168]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_18234
                                                                    lookup_head_p_197_18170]]))
                                                                    [f_headList_18229
                                                                    lookup_lst_195_18168]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_18234
                                                                    lookup_head_p_212_18160]]]))
                                                                    [f_headList_18229
                                                                    lookup_lst_210_18158]]
                                                                    (con integer 0))))
                                                                    voa_cached_outer_1_18024]])
                                                                    [Z_18195
                                                                    (lam lookup_self_170_18124
                                                                    (lam lookup_lst_171_18125
                                                                    (case
                                                                    [f_nullList_18231
                                                                    lookup_lst_171_18125]
                                                                    [(lam lookup_head_p_173_18127
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_18233
                                                                    lookup_head_p_173_18127]
                                                                    [(builtin bData)
                                                                    (con bytestring #5a5a)]]
                                                                    [lookup_self_170_18124
                                                                    [f_tailList_18230
                                                                    lookup_lst_171_18125]]
                                                                    [Z_18195
                                                                    (lam lookup_self_155_18134
                                                                    (lam lookup_lst_156_18135
                                                                    (case
                                                                    [f_nullList_18231
                                                                    lookup_lst_156_18135]
                                                                    [(lam lookup_head_p_158_18137
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_18233
                                                                    lookup_head_p_158_18137]
                                                                    [(builtin bData)
                                                                    (con bytestring #5151)]]
                                                                    [lookup_self_155_18134
                                                                    [f_tailList_18230
                                                                    lookup_lst_156_18135]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_18234
                                                                    lookup_head_p_158_18137]]))
                                                                    [f_headList_18229
                                                                    lookup_lst_156_18135]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_18234
                                                                    lookup_head_p_173_18127]]]))
                                                                    [f_headList_18229
                                                                    lookup_lst_171_18125]]
                                                                    (con integer 0))))
                                                                    voa_cached_outer_1_18024]])
                                                                    [Z_18195
                                                                    (lam lookup_self_131_18091
                                                                    (lam lookup_lst_132_18092
                                                                    (case
                                                                    [f_nullList_18231
                                                                    lookup_lst_132_18092]
                                                                    [(lam lookup_head_p_134_18094
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_18233
                                                                    lookup_head_p_134_18094]
                                                                    [(builtin bData)
                                                                    (con bytestring #4242)]]
                                                                    [lookup_self_131_18091
                                                                    [f_tailList_18230
                                                                    lookup_lst_132_18092]]
                                                                    [Z_18195
                                                                    (lam lookup_self_116_18101
                                                                    (lam lookup_lst_117_18102
                                                                    (case
                                                                    [f_nullList_18231
                                                                    lookup_lst_117_18102]
                                                                    [(lam lookup_head_p_119_18104
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_18233
                                                                    lookup_head_p_119_18104]
                                                                    [(builtin bData)
                                                                    (con bytestring #4d31)]]
                                                                    [lookup_self_116_18101
                                                                    [f_tailList_18230
                                                                    lookup_lst_117_18102]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_18234
                                                                    lookup_head_p_119_18104]]))
                                                                    [f_headList_18229
                                                                    lookup_lst_117_18102]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_18234
                                                                    lookup_head_p_134_18094]]]))
                                                                    [f_headList_18229
                                                                    lookup_lst_132_18092]]
                                                                    (con integer 0))))
                                                                    voa_cached_outer_1_18024]])
                                                                    [Z_18195
                                                                    (lam lookup_self_92_18058
                                                                    (lam lookup_lst_93_18059
                                                                    (case
                                                                    [f_nullList_18231
                                                                    lookup_lst_93_18059]
                                                                    [(lam lookup_head_p_95_18061
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_18233
                                                                    lookup_head_p_95_18061]
                                                                    [(builtin bData)
                                                                    (con bytestring #4141)]]
                                                                    [lookup_self_92_18058
                                                                    [f_tailList_18230
                                                                    lookup_lst_93_18059]]
                                                                    [Z_18195
                                                                    (lam lookup_self_77_18068
                                                                    (lam lookup_lst_78_18069
                                                                    (case
                                                                    [f_nullList_18231
                                                                    lookup_lst_78_18069]
                                                                    [(lam lookup_head_p_80_18071
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_18233
                                                                    lookup_head_p_80_18071]
                                                                    [(builtin bData)
                                                                    (con bytestring #4e32)]]
                                                                    [lookup_self_77_18068
                                                                    [f_tailList_18230
                                                                    lookup_lst_78_18069]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_18234
                                                                    lookup_head_p_80_18071]]))
                                                                    [f_headList_18229
                                                                    lookup_lst_78_18069]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_18234
                                                                    lookup_head_p_95_18061]]]))
                                                                    [f_headList_18229
                                                                    lookup_lst_93_18059]]
                                                                    (con integer 0))))
                                                                    voa_cached_outer_1_18024]])
                                                                    [Z_18195
                                                                    (lam lookup_self_53_18025
                                                                    (lam lookup_lst_54_18026
                                                                    (case
                                                                    [f_nullList_18231
                                                                    lookup_lst_54_18026]
                                                                    [(lam lookup_head_p_56_18028
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_18233
                                                                    lookup_head_p_56_18028]
                                                                    [(builtin bData)
                                                                    (con bytestring #4141)]]
                                                                    [lookup_self_53_18025
                                                                    [f_tailList_18230
                                                                    lookup_lst_54_18026]]
                                                                    [Z_18195
                                                                    (lam lookup_self_38_18035
                                                                    (lam lookup_lst_39_18036
                                                                    (case
                                                                    [f_nullList_18231
                                                                    lookup_lst_39_18036]
                                                                    [(lam lookup_head_p_41_18038
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_18233
                                                                    lookup_head_p_41_18038]
                                                                    [(builtin bData)
                                                                    (con bytestring #4e31)]]
                                                                    [lookup_self_38_18035
                                                                    [f_tailList_18230
                                                                    lookup_lst_39_18036]]
                                                                    [(builtin unIData)
                                                                    [f_sndPair_18234
                                                                    lookup_head_p_41_18038]]))
                                                                    [f_headList_18229
                                                                    lookup_lst_39_18036]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_18234
                                                                    lookup_head_p_56_18028]]]))
                                                                    [f_headList_18229
                                                                    lookup_lst_54_18026]]
                                                                    (con integer 0))))
                                                                    voa_cached_outer_1_18024]])
                                                                    [(builtin unMapData)
                                                                    [f_headList_18229
                                                                    [f_tailList_18230
                                                                    [f_sndPair_18234
                                                                    [(builtin unConstrData)
                                                                    [f_headList_18229
                                                                    [(builtin unListData)
                                                                    [f_headList_18229
                                                                    [f_tailList_18230
                                                                    [f_tailList_18230
                                                                    pv11_pair_b_18208]]]]]]]]]]])
                                                                    (case
                                                                    [factor_18235
                                                                    pv11_list_h_18217]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_18217]
                                                                    (lam pv11_pair_a_18201
                                                                    (lam pv11_pair_b_18202
                                                                    (case
                                                                    pv11_pair_b_18202
                                                                    (lam pv11_list_h_18211
                                                                    (lam pv11_list_t_18212
                                                                    (case
                                                                    [f_nullList_18231
                                                                    pv11_list_t_18212]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_18201
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_18201
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [f_headList_18229
                                                                    v3_shape_tail_274_17975]])
                                                                    [f_tailList_18230
                                                                    v3_shape_tail_274_17975]])
                                                                    [f_headList_18229
                                                                    pv11_pair_b_18204]])
                                                                    [f_tailList_18230
                                                                    pv11_pair_b_18204]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                                     (error)))
                                                  [f_headList_18229
                                                    pv11_list_t_18228]]))
                                            (error))))
                                      (error)))))))))
                       (lam f_18196
                         [(lam x_18197
                            [f_18196 (lam v_18198 [x_18197 x_18197 v_18198])])
                           (lam x_18199
                             [f_18196 (lam v_18200 [x_18199 x_18199 v_18200])])])])
                    (lam ctx_18236
                      [f_chooseData_18232
                        ctx_18236
                        (con bool True)
                        (con bool False)
                        (con bool False)
                        (con bool False)
                        (con bool False)])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin chooseData))])
        (force (builtin nullList))])
     (force (builtin tailList))])
  (force (builtin headList))])