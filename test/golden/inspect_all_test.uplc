(program 1.1.0
[(lam f_mkCons_11150
   [(lam f_headList_11151
      [(lam f_tailList_11152
         [(lam f_chooseData_11153
            [(lam factor_11154
               [(lam cse_0_11149
                  (lam ctx_0
                    (case
                      [factor_11154 ctx_0]
                      (error)
                      (case
                        [(builtin unConstrData) ctx_0]
                        (lam pv11_pair_a_11129
                          (lam pv11_pair_b_11130
                            (case
                              [(builtin equalsInteger)
                                pv11_pair_a_11129
                                (con integer 0)]
                              (error)
                              (case
                                pv11_pair_b_11130
                                (lam pv11_list_h_11147
                                  (lam pv11_list_t_11148
                                    (case
                                      pv11_list_t_11148
                                      (lam pv11_list_h_11145
                                        (lam pv11_list_t_11146
                                          [(lam D_REDEEMER_10956
                                             (case
                                               pv11_list_t_11146
                                               (lam pv11_list_h_11143
                                                 (lam pv11_list_t_11144
                                                   (case
                                                     pv11_list_t_11144
                                                     (lam pv11_list_h_11141
                                                       (lam pv11_list_t_11142
                                                         (error)))
                                                     (case
                                                       [factor_11154
                                                         pv11_list_h_11147]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_11147]
                                                         (lam pv11_pair_a_11127
                                                           (lam pv11_pair_b_11128
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_11127
                                                                 (con integer 0)]
                                                               (error)
                                                               (case
                                                                 [(force
                                                                    (builtin nullList))
                                                                   [f_tailList_11152
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 15)
                                                                    pv11_pair_b_11128]]]
                                                                 (error)
                                                                 (case
                                                                   [factor_11154
                                                                    pv11_list_h_11143]
                                                                   (error)
                                                                   (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_11143]
                                                                    (lam pv11_pair_a_11125
                                                                    (lam pv11_pair_b_11126
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_11125
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_11126
                                                                    (lam pv11_list_h_11139
                                                                    (lam pv11_list_t_11140
                                                                    (case
                                                                    pv11_list_t_11140
                                                                    (lam pv11_list_h_11137
                                                                    (lam pv11_list_t_11138
                                                                    (case
                                                                    pv11_list_t_11138
                                                                    (lam pv11_list_h_11135
                                                                    (lam pv11_list_t_11136
                                                                    (error)))
                                                                    (case
                                                                    [factor_11154
                                                                    pv11_list_h_11139]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_11139]
                                                                    (lam pv11_pair_a_11123
                                                                    (lam pv11_pair_b_11124
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_11123
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_176_11021
                                                                    [(lam v3_pay_txid_162_11022
                                                                    [(lam v3_shape_tail_177_11023
                                                                    [(lam v3_pay_idx_163_11024
                                                                    (case
                                                                    v3_shape_tail_177_11023
                                                                    (lam pv11_list_h_11133
                                                                    (lam pv11_list_t_11134
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_11153
                                                                    v3_pay_txid_162_11022
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_11153
                                                                    v3_pay_idx_163_11024
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_144_11058
                                                                    [(lam lu_acc_32_11061
                                                                    [(lam lu_acc_42_11067
                                                                    [(lam lu_head_50_11068
                                                                    [(lam lu_tail_51_11069
                                                                    [(lam lu_acc_58_11076
                                                                    [(lam lu_head_69_11077
                                                                    [(lam lu_tail_70_11078
                                                                    [(lam lu_head_71_11079
                                                                    [(lam lu_tail_72_11080
                                                                    [(lam lu_acc_80_11088
                                                                    [(lam lu_head_94_11089
                                                                    [(lam lu_tail_95_11090
                                                                    [(lam lu_head_96_11091
                                                                    [(lam lu_tail_97_11092
                                                                    [(lam lu_head_98_11093
                                                                    [(lam lu_tail_99_11094
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(lam f_11113
                                                                    [(lam x_11116
                                                                    [f_11113
                                                                    (lam v_11117
                                                                    [x_11116
                                                                    x_11116
                                                                    v_11117])])
                                                                    (lam x_11114
                                                                    [f_11113
                                                                    (lam v_11115
                                                                    [x_11114
                                                                    x_11114
                                                                    v_11115])])])
                                                                    (lam self_138_11105
                                                                    (lam lst_125_11106
                                                                    (lam acc_126_11107
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_125_11106]
                                                                    [(lam head_133_11109
                                                                    [(lam tail_135_11111
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    head_133_11109
                                                                    [(builtin iData)
                                                                    (con integer 7)]]
                                                                    [self_138_11105
                                                                    tail_135_11111
                                                                    acc_126_11107]
                                                                    [self_138_11105
                                                                    tail_135_11111
                                                                    [(builtin addInteger)
                                                                    acc_126_11107
                                                                    (con integer 1)]]))
                                                                    [f_tailList_11152
                                                                    lst_125_11106]])
                                                                    [f_headList_11151
                                                                    lst_125_11106]]
                                                                    acc_126_11107))))
                                                                    [f_mkCons_11150
                                                                    lu_head_94_11089
                                                                    [f_mkCons_11150
                                                                    lu_head_96_11091
                                                                    [f_mkCons_11150
                                                                    lu_head_98_11093
                                                                    [f_mkCons_11150
                                                                    [f_headList_11151
                                                                    lu_tail_99_11094]
                                                                    [cse_0_11149
                                                                    [f_tailList_11152
                                                                    [f_tailList_11152
                                                                    lu_tail_99_11094]]]]]]]
                                                                    (con integer 0)]
                                                                    (con integer 3)]
                                                                    (error)
                                                                    (con unit ())))
                                                                    [f_tailList_11152
                                                                    lu_tail_97_11092]])
                                                                    [f_headList_11151
                                                                    lu_tail_97_11092]])
                                                                    [f_tailList_11152
                                                                    lu_tail_95_11090]])
                                                                    [f_headList_11151
                                                                    lu_tail_95_11090]])
                                                                    [f_tailList_11152
                                                                    lu_acc_80_11088]])
                                                                    [f_headList_11151
                                                                    lu_acc_80_11088]])
                                                                    [f_mkCons_11150
                                                                    lu_head_69_11077
                                                                    [f_mkCons_11150
                                                                    lu_head_71_11079
                                                                    [f_mkCons_11150
                                                                    [f_headList_11151
                                                                    lu_tail_72_11080]
                                                                    [f_mkCons_11150
                                                                    [(builtin iData)
                                                                    (con integer 5)]
                                                                    [f_tailList_11152
                                                                    [f_tailList_11152
                                                                    lu_tail_72_11080]]]]]]])
                                                                    [f_tailList_11152
                                                                    lu_tail_70_11078]])
                                                                    [f_headList_11151
                                                                    lu_tail_70_11078]])
                                                                    [f_tailList_11152
                                                                    lu_acc_58_11076]])
                                                                    [f_headList_11151
                                                                    lu_acc_58_11076]])
                                                                    [f_mkCons_11150
                                                                    lu_head_50_11068
                                                                    [f_mkCons_11150
                                                                    [f_headList_11151
                                                                    lu_tail_51_11069]
                                                                    [cse_0_11149
                                                                    [f_tailList_11152
                                                                    [f_tailList_11152
                                                                    lu_tail_51_11069]]]]]])
                                                                    [f_tailList_11152
                                                                    lu_acc_42_11067]])
                                                                    [f_headList_11151
                                                                    lu_acc_42_11067]])
                                                                    [f_mkCons_11150
                                                                    [f_headList_11151
                                                                    lu_acc_32_11061]
                                                                    [f_mkCons_11150
                                                                    [(builtin iData)
                                                                    (con integer 11)]
                                                                    [f_tailList_11152
                                                                    [f_tailList_11152
                                                                    lu_acc_32_11061]]]]])
                                                                    [cse_0_11149
                                                                    [f_tailList_11152
                                                                    [(lam wsl_elem_2_30
                                                                    [f_mkCons_11150
                                                                    wsl_elem_2_30
                                                                    [f_mkCons_11150
                                                                    wsl_elem_2_30
                                                                    [f_mkCons_11150
                                                                    wsl_elem_2_30
                                                                    [f_mkCons_11150
                                                                    wsl_elem_2_30
                                                                    [f_mkCons_11150
                                                                    wsl_elem_2_30
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]])
                                                                    [(builtin iData)
                                                                    (con integer 0)]]]]])
                                                                    (case
                                                                    [factor_11154
                                                                    pv11_list_h_11137]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_11137]
                                                                    (lam pv11_pair_a_11121
                                                                    (lam pv11_pair_b_11122
                                                                    (case
                                                                    pv11_pair_b_11122
                                                                    (lam pv11_list_h_11131
                                                                    (lam pv11_list_t_11132
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_11132]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_11121
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_11121
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [f_headList_11151
                                                                    v3_shape_tail_176_11021]])
                                                                    [f_tailList_11152
                                                                    v3_shape_tail_176_11021]])
                                                                    [f_headList_11151
                                                                    pv11_pair_b_11124]])
                                                                    [f_tailList_11152
                                                                    pv11_pair_b_11124]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                               (error)))
                                            [f_headList_11151
                                              pv11_list_t_11148]]))
                                      (error))))
                                (error)))))))))
                 [f_mkCons_11150 [(builtin iData) (con integer 7)]]])
              (lam ctx_11155
                [f_chooseData_11153
                  ctx_11155
                  (con bool True)
                  (con bool False)
                  (con bool False)
                  (con bool False)
                  (con bool False)])])
           (force (builtin chooseData))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin mkCons))])