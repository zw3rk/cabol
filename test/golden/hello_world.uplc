(program 1.1.0
[(lam f_headList_6908
   [(lam f_chooseData_6909
      [(lam factor_6910
         (lam ctx_0
           (case
             [factor_6910 ctx_0]
             (error)
             (case
               [(builtin unConstrData) ctx_0]
               (lam pv11_pair_a_6886
                 (lam pv11_pair_b_6887
                   (case
                     [(builtin equalsInteger) pv11_pair_a_6886 (con integer 0)]
                     (error)
                     (case
                       pv11_pair_b_6887
                       (lam pv11_list_h_6906
                         (lam pv11_list_t_6907
                           (case
                             pv11_list_t_6907
                             (lam pv11_list_h_6904
                               (lam pv11_list_t_6905
                                 (case
                                   pv11_list_t_6905
                                   (lam pv11_list_h_6902
                                     (lam pv11_list_t_6903
                                       (case
                                         pv11_list_t_6903
                                         (lam pv11_list_h_6900
                                           (lam pv11_list_t_6901 (error)))
                                         (case
                                           [factor_6910 pv11_list_h_6906]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_6906]
                                             (lam pv11_pair_a_6884
                                               (lam pv11_pair_b_6885
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_6884
                                                     (con integer 0)]
                                                   (error)
                                                   (case
                                                     [(force
                                                        (builtin nullList))
                                                       [(force
                                                          (builtin tailList))
                                                         [(force
                                                            (builtin dropList))
                                                           (con integer 15)
                                                           pv11_pair_b_6885]]]
                                                     (error)
                                                     (case
                                                       [factor_6910
                                                         pv11_list_h_6902]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_6902]
                                                         (lam pv11_pair_a_6882
                                                           (lam pv11_pair_b_6883
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_6882
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_6883
                                                                 (lam pv11_list_h_6898
                                                                   (lam pv11_list_t_6899
                                                                    (case
                                                                    pv11_list_t_6899
                                                                    (lam pv11_list_h_6896
                                                                    (lam pv11_list_t_6897
                                                                    (case
                                                                    pv11_list_t_6897
                                                                    (lam pv11_list_h_6894
                                                                    (lam pv11_list_t_6895
                                                                    (error)))
                                                                    (case
                                                                    [factor_6910
                                                                    pv11_list_h_6898]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6898]
                                                                    (lam pv11_pair_a_6880
                                                                    (lam pv11_pair_b_6881
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6880
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_62_6818
                                                                    [(lam v3_pay_txid_48_6819
                                                                    [(lam v3_shape_tail_63_6820
                                                                    [(lam v3_pay_idx_49_6821
                                                                    (case
                                                                    v3_shape_tail_63_6820
                                                                    (lam pv11_list_h_6892
                                                                    (lam pv11_list_t_6893
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_6909
                                                                    v3_pay_txid_48_6819
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_6909
                                                                    v3_pay_idx_49_6821
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_6910
                                                                    pv11_list_h_6896]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6896]
                                                                    (lam pv11_pair_a_6878
                                                                    (lam pv11_pair_b_6879
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6878
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_6879
                                                                    (lam pv11_list_h_6890
                                                                    (lam pv11_list_t_6891
                                                                    (case
                                                                    pv11_list_t_6891
                                                                    (lam pv11_list_h_6888
                                                                    (lam pv11_list_t_6889
                                                                    (error)))
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_6908
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6904]]]]
                                                                    (con bytestring #48656c6c6f2c20576f726c6421)]
                                                                    (error)
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(lam f_6869
                                                                    [(lam x_6872
                                                                    [f_6869
                                                                    (lam v_6873
                                                                    [x_6872
                                                                    x_6872
                                                                    v_6873])])
                                                                    (lam x_6870
                                                                    [f_6869
                                                                    (lam v_6871
                                                                    [x_6870
                                                                    x_6870
                                                                    v_6871])])])
                                                                    (lam contains_rec_6866
                                                                    (lam elem_6867
                                                                    (lam lst_6868
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_6868]
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    elem_6867
                                                                    [f_headList_6908
                                                                    lst_6868]]
                                                                    [contains_rec_6866
                                                                    elem_6867
                                                                    [(force
                                                                    (builtin tailList))
                                                                    lst_6868]]
                                                                    (con bool True))
                                                                    (con bool False)))))
                                                                    [f_headList_6908
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6890]]]
                                                                    [(builtin unListData)
                                                                    [f_headList_6908
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 7)
                                                                    pv11_pair_b_6885]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))])))))
                                                                    (error)))))))))))
                                                                    [f_headList_6908
                                                                    v3_shape_tail_62_6818]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_62_6818]])
                                                                    [f_headList_6908
                                                                    pv11_pair_b_6881]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_6881]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error))))
                             (error))))
                       (error)))))))))
        (lam ctx_6911
          [f_chooseData_6909
            ctx_6911
            (con bool True)
            (con bool False)
            (con bool False)
            (con bool False)
            (con bool False)])])
     (force (builtin chooseData))])
  (force (builtin headList))])