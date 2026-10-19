(program 1.1.0
[(lam f_ifThenElse_6335
   [(lam f_headList_6336
      [(lam f_tailList_6337
         [(lam f_nullList_6338
            [(lam f_fstPair_6339
               [(lam f_sndPair_6340
                  [(lam Z_6329
                     (lam ctx_0
                       (force
                         [f_ifThenElse_6335
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_6201 (con integer 0))
                               (lam choose_data_case_6200 (con integer 1))
                               (lam choose_data_case_6199 (con integer 2))
                               (lam choose_data_case_6198 (con integer 3))
                               (lam choose_data_case_6197 (con integer 4))
                               (lam choose_data_case_6196 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_6204
                                (force
                                  [f_ifThenElse_6335
                                    [(builtin equalsInteger)
                                      [f_fstPair_6339 v3_ctx_pair_6204]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_6207
                                         (force
                                           [f_ifThenElse_6335
                                             [f_nullList_6338
                                               v3_ctx_fields_6207]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_155_6209
                                                  [(lam VRN_TRANSACTION_6210
                                                     (force
                                                       [f_ifThenElse_6335
                                                         [f_nullList_6338
                                                           v3_shape_tail_155_6209]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_157_6212
                                                              [(lam VRN_REDEEMER_6213
                                                                 (force
                                                                   [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_157_6212]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_159_6215
                                                                    [(lam SCRIPT_INFO_6216
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_159_6215]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    VRN_TRANSACTION_6210
                                                                    (lam choose_data_case_6223
                                                                    (con integer 0))
                                                                    (lam choose_data_case_6222
                                                                    (con integer 1))
                                                                    (lam choose_data_case_6221
                                                                    (con integer 2))
                                                                    (lam choose_data_case_6220
                                                                    (con integer 3))
                                                                    (lam choose_data_case_6219
                                                                    (con integer 4))
                                                                    (lam choose_data_case_6218
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_6226
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6339
                                                                    v3_txinfo_pair_6226]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_6229
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_txinfo_fields_6229]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_6231
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_80_6231]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_6233
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_82_6233]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_6235
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_84_6235]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_86_6237
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_86_6237]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_88_6239
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_88_6239]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_6241
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_90_6241]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_92_6243
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_92_6243]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_94_6245
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_94_6245]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_96_6247
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_96_6247]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_98_6249
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_98_6249]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_100_6251
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_100_6251]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_102_6253
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_102_6253]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_104_6255
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_104_6255]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_106_6257
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_106_6257]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_108_6259
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_108_6259]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_108_6259]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_6216
                                                                    (lam choose_data_case_6268
                                                                    (con integer 0))
                                                                    (lam choose_data_case_6267
                                                                    (con integer 1))
                                                                    (lam choose_data_case_6266
                                                                    (con integer 2))
                                                                    (lam choose_data_case_6265
                                                                    (con integer 3))
                                                                    (lam choose_data_case_6264
                                                                    (con integer 4))
                                                                    (lam choose_data_case_6263
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_mint_pair_6271
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6339
                                                                    v3_mint_pair_6271]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_mint_fields_6274
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_mint_fields_6274]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_64_6276
                                                                    [(lam v3_mint_currency_data_6277
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    v3_shape_tail_64_6276]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_mint_currency_data_6277
                                                                    (lam choose_data_case_6284
                                                                    (con integer 0))
                                                                    (lam choose_data_case_6283
                                                                    (con integer 1))
                                                                    (lam choose_data_case_6282
                                                                    (con integer 2))
                                                                    (lam choose_data_case_6281
                                                                    (con integer 3))
                                                                    (lam choose_data_case_6280
                                                                    (con integer 4))
                                                                    (lam choose_data_case_6279
                                                                    (con integer 5))]
                                                                    (con integer 4)]
                                                                    (delay
                                                                    [(lam v3_mint_currency_bytes_6287
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [(builtin equalsData)
                                                                    v3_mint_currency_data_6277
                                                                    [(builtin bData)
                                                                    v3_mint_currency_bytes_6287]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [(builtin equalsInteger)
                                                                    [Z_6329
                                                                    (lam lookup_self_39_6297
                                                                    (lam lookup_lst_40_6298
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    lookup_lst_40_6298]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_42_6300
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_6339
                                                                    lookup_head_p_42_6300]
                                                                    [(builtin bData)
                                                                    v3_mint_currency_bytes_6287]]
                                                                    (delay
                                                                    [Z_6329
                                                                    (lam lookup_self_24_6306
                                                                    (lam lookup_lst_25_6307
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [f_nullList_6338
                                                                    lookup_lst_25_6307]
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    [(lam lookup_head_p_27_6309
                                                                    (force
                                                                    [f_ifThenElse_6335
                                                                    [(builtin equalsData)
                                                                    [f_fstPair_6339
                                                                    lookup_head_p_27_6309]
                                                                    [f_headList_6336
                                                                    [f_sndPair_6340
                                                                    [(builtin unConstrData)
                                                                    VRN_REDEEMER_6213]]]]
                                                                    (delay
                                                                    [(builtin unIData)
                                                                    [f_sndPair_6340
                                                                    lookup_head_p_27_6309]])
                                                                    (delay
                                                                    [lookup_self_24_6306
                                                                    [f_tailList_6337
                                                                    lookup_lst_25_6307]])]))
                                                                    [f_headList_6336
                                                                    lookup_lst_25_6307]])])))
                                                                    [(builtin unMapData)
                                                                    [f_sndPair_6340
                                                                    lookup_head_p_42_6300]]])
                                                                    (delay
                                                                    [lookup_self_39_6297
                                                                    [f_tailList_6337
                                                                    lookup_lst_40_6298]])]))
                                                                    [f_headList_6336
                                                                    lookup_lst_40_6298]])])))
                                                                    [(builtin unMapData)
                                                                    [f_headList_6336
                                                                    [f_tailList_6337
                                                                    [f_tailList_6337
                                                                    [f_tailList_6337
                                                                    [f_tailList_6337
                                                                    v3_txinfo_fields_6229]]]]]]]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unBData)
                                                                    v3_mint_currency_data_6277]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6336
                                                                    v3_mint_fields_6274]])
                                                                    [f_tailList_6337
                                                                    v3_mint_fields_6274]])]))
                                                                    [f_sndPair_6340
                                                                    v3_mint_pair_6271]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_6216]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_106_6257]])]))
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_104_6255]])]))
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_102_6253]])]))
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_100_6251]])]))
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_98_6249]])]))
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_96_6247]])]))
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_94_6245]])]))
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_92_6243]])]))
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_90_6241]])]))
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_88_6239]])]))
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_86_6237]])]))
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_84_6235]])]))
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_82_6233]])]))
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_80_6231]])]))
                                                                    [f_tailList_6337
                                                                    v3_txinfo_fields_6229]])]))
                                                                    [f_sndPair_6340
                                                                    v3_txinfo_pair_6226]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    VRN_TRANSACTION_6210]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6336
                                                                    v3_shape_tail_157_6212]])
                                                                    [f_tailList_6337
                                                                    v3_shape_tail_157_6212]])]))
                                                                [f_headList_6336
                                                                  v3_shape_tail_155_6209]])
                                                             [f_tailList_6337
                                                               v3_shape_tail_155_6209]])]))
                                                    [f_headList_6336
                                                      v3_ctx_fields_6207]])
                                                 [f_tailList_6337
                                                   v3_ctx_fields_6207]])]))
                                        [f_sndPair_6340 v3_ctx_pair_6204]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_6330
                      [(lam x_6331
                         [f_6330 (lam v_6332 [x_6331 x_6331 v_6332])])
                        (lam x_6333
                          [f_6330 (lam v_6334 [x_6333 x_6333 v_6334])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])