(program 1.1.0
[(lam f_headList_6225
   [(lam f_tailList_6226
      [(lam factor_6227
         [(lam Z_6201
            (lam ctx_0
              (case
                [factor_6227 ctx_0]
                (error)
                (case
                  [(builtin unConstrData) ctx_0]
                  (lam pv11_pair_a_6211
                    (lam pv11_pair_b_6212
                      (case
                        [(builtin equalsInteger)
                          pv11_pair_a_6211
                          (con integer 0)]
                        (error)
                        (case
                          pv11_pair_b_6212
                          (lam pv11_list_h_6223
                            (lam pv11_list_t_6224
                              (case
                                pv11_list_t_6224
                                (lam pv11_list_h_6221
                                  (lam pv11_list_t_6222
                                    (case
                                      pv11_list_t_6222
                                      (lam pv11_list_h_6219
                                        (lam pv11_list_t_6220
                                          (case
                                            pv11_list_t_6220
                                            (lam pv11_list_h_6217
                                              (lam pv11_list_t_6218 (error)))
                                            (case
                                              [factor_6227 pv11_list_h_6223]
                                              (error)
                                              (case
                                                [(builtin unConstrData)
                                                  pv11_list_h_6223]
                                                (lam pv11_pair_a_6209
                                                  (lam pv11_pair_b_6210
                                                    (case
                                                      [(builtin equalsInteger)
                                                        pv11_pair_a_6209
                                                        (con integer 0)]
                                                      (error)
                                                      (case
                                                        [(force
                                                           (builtin nullList))
                                                          [f_tailList_6226
                                                            [(force
                                                               (builtin dropList))
                                                              (con integer 15)
                                                              pv11_pair_b_6210]]]
                                                        (error)
                                                        (case
                                                          [factor_6227
                                                            pv11_list_h_6219]
                                                          (error)
                                                          (case
                                                            [(builtin unConstrData)
                                                              pv11_list_h_6219]
                                                            (lam pv11_pair_a_6207
                                                              (lam pv11_pair_b_6208
                                                                (case
                                                                  [(builtin equalsInteger)
                                                                    pv11_pair_a_6207
                                                                    (con integer 0)]
                                                                  (error)
                                                                  (case
                                                                    pv11_pair_b_6208
                                                                    (lam pv11_list_h_6215
                                                                    (lam pv11_list_t_6216
                                                                    (case
                                                                    pv11_list_t_6216
                                                                    (lam pv11_list_h_6213
                                                                    (lam pv11_list_t_6214
                                                                    (error)))
                                                                    [(lam link_fields_cached_vrp_redeemer_1_6129
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [Z_6201
                                                                    (lam contains_rec_6143
                                                                    (lam elem_6144
                                                                    (lam lst_6145
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_6145]
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    elem_6144
                                                                    [f_headList_6225
                                                                    lst_6145]]
                                                                    [contains_rec_6143
                                                                    elem_6144
                                                                    [f_tailList_6226
                                                                    lst_6145]]
                                                                    (con bool True))
                                                                    (con bool False)))))
                                                                    [f_headList_6225
                                                                    [f_tailList_6226
                                                                    link_fields_cached_vrp_redeemer_1_6129]]
                                                                    [(builtin unListData)
                                                                    [f_headList_6225
                                                                    [f_tailList_6226
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 7)
                                                                    pv11_pair_b_6210]]]]]
                                                                    (delay
                                                                    [(lam WS_CONCAT_6158
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [Z_6201
                                                                    (lam lookup_self_89_6168
                                                                    (lam lookup_lst_90_6169
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_90_6169]
                                                                    [(lam lookup_head_p_92_6171
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_92_6171]
                                                                    pv11_list_h_6215]
                                                                    [lookup_self_89_6168
                                                                    [f_tailList_6226
                                                                    lookup_lst_90_6169]]
                                                                    [Z_6201
                                                                    (lam lookup_self_74_6177
                                                                    (lam lookup_lst_75_6178
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lookup_lst_75_6178]
                                                                    [(lam lookup_head_p_77_6180
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    lookup_head_p_77_6180]
                                                                    [(builtin bData)
                                                                    [(builtin sha2_256)
                                                                    WS_CONCAT_6158]]]
                                                                    [lookup_self_74_6177
                                                                    [f_tailList_6226
                                                                    lookup_lst_75_6178]]
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_77_6180]]))
                                                                    [f_headList_6225
                                                                    lookup_lst_75_6178]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    lookup_head_p_92_6171]]]))
                                                                    [f_headList_6225
                                                                    lookup_lst_90_6169]]
                                                                    (con integer 0))))
                                                                    [(builtin unMapData)
                                                                    [f_headList_6225
                                                                    [f_tailList_6226
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 3)
                                                                    pv11_pair_b_6210]]]]]
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))
                                                                    [(builtin appendByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_6225
                                                                    link_fields_cached_vrp_redeemer_1_6129]]
                                                                    [(builtin unBData)
                                                                    [f_headList_6225
                                                                    [f_tailList_6226
                                                                    link_fields_cached_vrp_redeemer_1_6129]]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6221]]])))
                                                                    (error))))))))))))))))
                                      (error))))
                                (error))))
                          (error)))))))))
           (lam f_6202
             [(lam x_6203 [f_6202 (lam v_6204 [x_6203 x_6203 v_6204])])
               (lam x_6205 [f_6202 (lam v_6206 [x_6205 x_6205 v_6206])])])])
        (lam ctx_6228
          [(force (builtin chooseData))
            ctx_6228
            (con bool True)
            (con bool False)
            (con bool False)
            (con bool False)
            (con bool False)])])
     (force (builtin tailList))])
  (force (builtin headList))])