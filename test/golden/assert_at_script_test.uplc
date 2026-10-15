(program 1.1.0
[(lam f_ifThenElse_5822
   [(lam f_headList_5823
      [(lam f_tailList_5824
         [(lam f_nullList_5825
            [(lam f_fstPair_5826
               [(lam f_sndPair_5827
                  (lam ctx_0
                    (force
                      [f_ifThenElse_5822
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_5705 (con integer 0))
                            (lam choose_data_case_5704 (con integer 1))
                            (lam choose_data_case_5703 (con integer 2))
                            (lam choose_data_case_5702 (con integer 3))
                            (lam choose_data_case_5701 (con integer 4))
                            (lam choose_data_case_5700 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_5708
                             (force
                               [f_ifThenElse_5822
                                 [(builtin equalsInteger)
                                   [f_fstPair_5826 v3_ctx_pair_5708]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_5711
                                      (force
                                        [f_ifThenElse_5822
                                          [f_nullList_5825 v3_ctx_fields_5711]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_155_5713
                                               [(lam D_TRANSACTION_5714
                                                  (force
                                                    [f_ifThenElse_5822
                                                      [f_nullList_5825
                                                        v3_shape_tail_155_5713]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_157_5716
                                                           [(lam D_REDEEMER_5717
                                                              (force
                                                                [f_ifThenElse_5822
                                                                  [f_nullList_5825
                                                                    v3_shape_tail_157_5716]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_159_5719
                                                                    [(lam SCRIPT_INFO_5720
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_159_5719]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_5714
                                                                    (lam choose_data_case_5727
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5726
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5725
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5724
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5723
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5722
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_5730
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5826
                                                                    v3_txinfo_pair_5730]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5733
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_txinfo_fields_5733]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_5735
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_80_5735]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_5737
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_82_5737]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_5739
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_84_5739]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_86_5741
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_86_5741]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_88_5743
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_88_5743]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_5745
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_90_5745]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_92_5747
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_92_5747]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_94_5749
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_94_5749]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_96_5751
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_96_5751]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_98_5753
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_98_5753]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_100_5755
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_100_5755]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_102_5757
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_102_5757]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_104_5759
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_104_5759]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_106_5761
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_106_5761]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_108_5763
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_108_5763]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_108_5763]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5720
                                                                    (lam choose_data_case_5772
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5771
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5770
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5769
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5768
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5767
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5775
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5826
                                                                    v3_si_pair_5775]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_5778
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_si_fields_5778]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_59_5780
                                                                    [(lam CURRENT_SPENDING_UTXO_5781
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_59_5780]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_5783
                                                                    [(lam v3_maybeDatum_5784
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_61_5783]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_5784
                                                                    (lam choose_data_case_5791
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5790
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5789
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5788
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5787
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5786
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_5794
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5826
                                                                    v3_md_pair_5794]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_5797
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_md_fields_5797]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_43_5799
                                                                    [(lam D_DATUM_5800
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [f_nullList_5825
                                                                    v3_shape_tail_43_5799]
                                                                    (delay
                                                                    [(lam ash_pc_pair_7_5816
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5826
                                                                    ash_pc_pair_7_5816]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5822
                                                                    [(builtin equalsData)
                                                                    [f_headList_5823
                                                                    [f_sndPair_5827
                                                                    ash_pc_pair_7_5816]]
                                                                    [(builtin bData)
                                                                    (con bytestring #abababababababababababababababababababababababababababab)]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_5823
                                                                    [f_sndPair_5827
                                                                    [(builtin unConstrData)
                                                                    [f_headList_5823
                                                                    [f_sndPair_5827
                                                                    [(builtin unConstrData)
                                                                    [f_headList_5823
                                                                    [(builtin unListData)
                                                                    [f_headList_5823
                                                                    [f_tailList_5824
                                                                    [f_tailList_5824
                                                                    [f_sndPair_5827
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_5714]]]]]]]]]]]]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5823
                                                                    v3_md_fields_5797]])
                                                                    [f_tailList_5824
                                                                    v3_md_fields_5797]])]))
                                                                    [f_sndPair_5827
                                                                    v3_md_pair_5794]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_5784]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5823
                                                                    v3_shape_tail_59_5780]])
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_59_5780]])]))
                                                                    [f_headList_5823
                                                                    v3_si_fields_5778]])
                                                                    [f_tailList_5824
                                                                    v3_si_fields_5778]])]))
                                                                    [f_sndPair_5827
                                                                    v3_si_pair_5775]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5720]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_106_5761]])]))
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_104_5759]])]))
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_102_5757]])]))
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_100_5755]])]))
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_98_5753]])]))
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_96_5751]])]))
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_94_5749]])]))
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_92_5747]])]))
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_90_5745]])]))
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_88_5743]])]))
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_86_5741]])]))
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_84_5739]])]))
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_82_5737]])]))
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_80_5735]])]))
                                                                    [f_tailList_5824
                                                                    v3_txinfo_fields_5733]])]))
                                                                    [f_sndPair_5827
                                                                    v3_txinfo_pair_5730]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_5714]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5823
                                                                    v3_shape_tail_157_5716]])
                                                                    [f_tailList_5824
                                                                    v3_shape_tail_157_5716]])]))
                                                             [f_headList_5823
                                                               v3_shape_tail_155_5713]])
                                                          [f_tailList_5824
                                                            v3_shape_tail_155_5713]])]))
                                                 [f_headList_5823
                                                   v3_ctx_fields_5711]])
                                              [f_tailList_5824
                                                v3_ctx_fields_5711]])]))
                                     [f_sndPair_5827 v3_ctx_pair_5708]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])