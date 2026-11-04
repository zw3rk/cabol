(program 1.1.0
[(lam f_chooseData_5992
   [(lam factor_5993
      (lam ctx_0
        (case
          [factor_5993 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_5970
              (lam pv11_pair_b_5971
                (case
                  [(builtin equalsInteger) pv11_pair_a_5970 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_5971
                    (lam pv11_list_h_5990
                      (lam pv11_list_t_5991
                        (case
                          pv11_list_t_5991
                          (lam pv11_list_h_5988
                            (lam pv11_list_t_5989
                              [(lam SPEND_REDEEMER_5847
                                 (case
                                   pv11_list_t_5989
                                   (lam pv11_list_h_5986
                                     (lam pv11_list_t_5987
                                       (case
                                         pv11_list_t_5987
                                         (lam pv11_list_h_5984
                                           (lam pv11_list_t_5985 (error)))
                                         (case
                                           [factor_5993 pv11_list_h_5990]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_5990]
                                             (lam pv11_pair_a_5968
                                               (lam pv11_pair_b_5969
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_5968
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
                                                           pv11_pair_b_5969]]]
                                                     (error)
                                                     (case
                                                       [factor_5993
                                                         pv11_list_h_5986]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_5986]
                                                         (lam pv11_pair_a_5966
                                                           (lam pv11_pair_b_5967
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_5966
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_5967
                                                                 (lam pv11_list_h_5982
                                                                   (lam pv11_list_t_5983
                                                                    (case
                                                                    pv11_list_t_5983
                                                                    (lam pv11_list_h_5980
                                                                    (lam pv11_list_t_5981
                                                                    (case
                                                                    pv11_list_t_5981
                                                                    (lam pv11_list_h_5978
                                                                    (lam pv11_list_t_5979
                                                                    (error)))
                                                                    (case
                                                                    [factor_5993
                                                                    pv11_list_h_5982]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5982]
                                                                    (lam pv11_pair_a_5964
                                                                    (lam pv11_pair_b_5965
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5964
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_54_5912
                                                                    [(lam v3_pay_txid_40_5913
                                                                    [(lam v3_shape_tail_55_5914
                                                                    [(lam v3_pay_idx_41_5915
                                                                    (case
                                                                    v3_shape_tail_55_5914
                                                                    (lam pv11_list_h_5976
                                                                    (lam pv11_list_t_5977
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_5992
                                                                    v3_pay_txid_40_5913
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_5992
                                                                    v3_pay_idx_41_5915
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_5993
                                                                    pv11_list_h_5980]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5980]
                                                                    (lam pv11_pair_a_5962
                                                                    (lam pv11_pair_b_5963
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_5962
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_5963
                                                                    (lam pv11_list_h_5974
                                                                    (lam pv11_list_t_5975
                                                                    (case
                                                                    pv11_list_t_5975
                                                                    (lam pv11_list_h_5972
                                                                    (lam pv11_list_t_5973
                                                                    (error)))
                                                                    [(lam link_fields_cached_spend_datum_1_5951
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    link_fields_cached_spend_datum_1_5951]]]
                                                                    [(builtin addInteger)
                                                                    [(builtin unIData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    link_fields_cached_spend_datum_1_5951]]
                                                                    (con integer 5)]]
                                                                    (con unit ())
                                                                    (error)))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_5974]]])))
                                                                    (error)))))))))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_54_5912]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_54_5912]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_5965]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_5965]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error)))
                                [(force (builtin headList)) pv11_list_t_5991]]))
                          (error))))
                    (error)))))))))
     (lam ctx_5994
       [f_chooseData_5992
         ctx_5994
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])