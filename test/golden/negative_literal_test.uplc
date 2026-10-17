(program 1.1.0
[(lam f_ifThenElse_4818
   [(lam f_headList_4819
      [(lam f_tailList_4820
         [(lam f_nullList_4821
            [(lam f_fstPair_4822
               [(lam f_sndPair_4823
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4818
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4711 (con integer 0))
                            (lam choose_data_case_4710 (con integer 1))
                            (lam choose_data_case_4709 (con integer 2))
                            (lam choose_data_case_4708 (con integer 3))
                            (lam choose_data_case_4707 (con integer 4))
                            (lam choose_data_case_4706 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4714
                             (force
                               [f_ifThenElse_4818
                                 [(builtin equalsInteger)
                                   [f_fstPair_4822 v3_ctx_pair_4714]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4717
                                      (force
                                        [f_ifThenElse_4818
                                          [f_nullList_4821 v3_ctx_fields_4717]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_164_4719
                                               [(lam D_TRANSACTION_4720
                                                  (force
                                                    [f_ifThenElse_4818
                                                      [f_nullList_4821
                                                        v3_shape_tail_164_4719]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_166_4722
                                                           [(lam D_REDEEMER_4723
                                                              (force
                                                                [f_ifThenElse_4818
                                                                  [f_nullList_4821
                                                                    v3_shape_tail_166_4722]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_168_4725
                                                                    [(lam SCRIPT_INFO_4726
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_168_4725]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4720
                                                                    (lam choose_data_case_4733
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4732
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4731
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4730
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4729
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4728
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4736
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4822
                                                                    v3_txinfo_pair_4736]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4739
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_txinfo_fields_4739]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_89_4741
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_89_4741]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_91_4743
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_91_4743]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_93_4745
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_93_4745]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_95_4747
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_95_4747]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_97_4749
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_97_4749]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_99_4751
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_99_4751]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_101_4753
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_101_4753]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_103_4755
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_103_4755]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_105_4757
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_105_4757]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_107_4759
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_107_4759]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_109_4761
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_109_4761]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_111_4763
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_111_4763]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_113_4765
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_113_4765]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_115_4767
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_115_4767]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_117_4769
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_117_4769]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_117_4769]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4726
                                                                    (lam choose_data_case_4778
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4777
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4776
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4775
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4774
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4773
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4781
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4822
                                                                    v3_si_pair_4781]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4784
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_si_fields_4784]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_68_4786
                                                                    [(lam CURRENT_SPENDING_UTXO_4787
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_68_4786]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_70_4789
                                                                    [(lam v3_maybeDatum_4790
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_70_4789]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4790
                                                                    (lam choose_data_case_4797
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4796
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4795
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4794
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4793
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4792
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4800
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4822
                                                                    v3_md_pair_4800]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4803
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_md_fields_4803]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_52_4805
                                                                    [(lam D_DATUM_4806
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [f_nullList_4821
                                                                    v3_shape_tail_52_4805]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4818
                                                                    [(builtin equalsInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_4819
                                                                    [f_sndPair_4823
                                                                    [(builtin unConstrData)
                                                                    D_REDEEMER_4723]]]]
                                                                    (con integer -1)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4819
                                                                    v3_md_fields_4803]])
                                                                    [f_tailList_4820
                                                                    v3_md_fields_4803]])]))
                                                                    [f_sndPair_4823
                                                                    v3_md_pair_4800]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4790]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4819
                                                                    v3_shape_tail_68_4786]])
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_68_4786]])]))
                                                                    [f_headList_4819
                                                                    v3_si_fields_4784]])
                                                                    [f_tailList_4820
                                                                    v3_si_fields_4784]])]))
                                                                    [f_sndPair_4823
                                                                    v3_si_pair_4781]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4726]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_115_4767]])]))
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_113_4765]])]))
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_111_4763]])]))
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_109_4761]])]))
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_107_4759]])]))
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_105_4757]])]))
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_103_4755]])]))
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_101_4753]])]))
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_99_4751]])]))
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_97_4749]])]))
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_95_4747]])]))
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_93_4745]])]))
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_91_4743]])]))
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_89_4741]])]))
                                                                    [f_tailList_4820
                                                                    v3_txinfo_fields_4739]])]))
                                                                    [f_sndPair_4823
                                                                    v3_txinfo_pair_4736]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4720]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4819
                                                                    v3_shape_tail_166_4722]])
                                                                    [f_tailList_4820
                                                                    v3_shape_tail_166_4722]])]))
                                                             [f_headList_4819
                                                               v3_shape_tail_164_4719]])
                                                          [f_tailList_4820
                                                            v3_shape_tail_164_4719]])]))
                                                 [f_headList_4819
                                                   v3_ctx_fields_4717]])
                                              [f_tailList_4820
                                                v3_ctx_fields_4717]])]))
                                     [f_sndPair_4823 v3_ctx_pair_4714]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])