(program 1.1.0
[(lam f_headList_6804
   [(lam f_tailList_6805
      [(lam f_chooseData_6806
         [(lam factor_6807
            (lam ctx_0
              (case
                [factor_6807 ctx_0]
                (error)
                (case
                  [(builtin unConstrData) ctx_0]
                  (lam pv11_pair_a_6784
                    (lam pv11_pair_b_6785
                      (case
                        [(builtin equalsInteger)
                          pv11_pair_a_6784
                          (con integer 0)]
                        (error)
                        (case
                          pv11_pair_b_6785
                          (lam pv11_list_h_6802
                            (lam pv11_list_t_6803
                              (case
                                pv11_list_t_6803
                                (lam pv11_list_h_6800
                                  (lam pv11_list_t_6801
                                    [(lam D_REDEEMER_6650
                                       (case
                                         pv11_list_t_6801
                                         (lam pv11_list_h_6798
                                           (lam pv11_list_t_6799
                                             (case
                                               pv11_list_t_6799
                                               (lam pv11_list_h_6796
                                                 (lam pv11_list_t_6797 (error)))
                                               (case
                                                 [factor_6807 pv11_list_h_6802]
                                                 (error)
                                                 (case
                                                   [(builtin unConstrData)
                                                     pv11_list_h_6802]
                                                   (lam pv11_pair_a_6782
                                                     (lam pv11_pair_b_6783
                                                       (case
                                                         [(builtin equalsInteger)
                                                           pv11_pair_a_6782
                                                           (con integer 0)]
                                                         (error)
                                                         (case
                                                           [(force
                                                              (builtin nullList))
                                                             [f_tailList_6805
                                                               [(force
                                                                  (builtin dropList))
                                                                 (con integer 15)
                                                                 pv11_pair_b_6783]]]
                                                           (error)
                                                           (case
                                                             [factor_6807
                                                               pv11_list_h_6798]
                                                             (error)
                                                             (case
                                                               [(builtin unConstrData)
                                                                 pv11_list_h_6798]
                                                               (lam pv11_pair_a_6780
                                                                 (lam pv11_pair_b_6781
                                                                   (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6780
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_6781
                                                                    (lam pv11_list_h_6794
                                                                    (lam pv11_list_t_6795
                                                                    (case
                                                                    pv11_list_t_6795
                                                                    (lam pv11_list_h_6792
                                                                    (lam pv11_list_t_6793
                                                                    (case
                                                                    pv11_list_t_6793
                                                                    (lam pv11_list_h_6790
                                                                    (lam pv11_list_t_6791
                                                                    (error)))
                                                                    (case
                                                                    [factor_6807
                                                                    pv11_list_h_6794]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6794]
                                                                    (lam pv11_pair_a_6778
                                                                    (lam pv11_pair_b_6779
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6778
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_84_6715
                                                                    [(lam v3_pay_txid_70_6716
                                                                    [(lam v3_shape_tail_85_6717
                                                                    [(lam v3_pay_idx_71_6718
                                                                    (case
                                                                    v3_shape_tail_85_6717
                                                                    (lam pv11_list_h_6788
                                                                    (lam pv11_list_t_6789
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_6806
                                                                    v3_pay_txid_70_6716
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_6806
                                                                    v3_pay_idx_71_6718
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_52_6752
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    [f_headList_6804
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_6804
                                                                    [f_tailList_6805
                                                                    [f_tailList_6805
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_6804
                                                                    [(builtin unListData)
                                                                    [f_headList_6804
                                                                    [f_tailList_6805
                                                                    [f_tailList_6805
                                                                    pv11_pair_b_6783]]]]]]]]]]]]]
                                                                    [(builtin constrData)
                                                                    (con integer 0)
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin bData)
                                                                    (con bytestring #61626364616263646162636461626364616263646162636461626364)]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    (con integer 1000000)]
                                                                    [(force
                                                                    (builtin mkCons))
                                                                    [(builtin iData)
                                                                    (con integer 9999999)]
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]]
                                                                    (error)
                                                                    (con unit ())))
                                                                    (case
                                                                    [factor_6807
                                                                    pv11_list_h_6792]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6792]
                                                                    (lam pv11_pair_a_6776
                                                                    (lam pv11_pair_b_6777
                                                                    (case
                                                                    pv11_pair_b_6777
                                                                    (lam pv11_list_h_6786
                                                                    (lam pv11_list_t_6787
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_6787]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6776
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6776
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [f_headList_6804
                                                                    v3_shape_tail_84_6715]])
                                                                    [f_tailList_6805
                                                                    v3_shape_tail_84_6715]])
                                                                    [f_headList_6804
                                                                    pv11_pair_b_6779]])
                                                                    [f_tailList_6805
                                                                    pv11_pair_b_6779]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                         (error)))
                                      [f_headList_6804 pv11_list_t_6803]]))
                                (error))))
                          (error)))))))))
           (lam ctx_6808
             [f_chooseData_6806
               ctx_6808
               (con bool True)
               (con bool False)
               (con bool False)
               (con bool False)
               (con bool False)])])
        (force (builtin chooseData))])
     (force (builtin tailList))])
  (force (builtin headList))])