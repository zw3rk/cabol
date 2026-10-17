(program 1.1.0
[(lam f_ifThenElse_4853
   [(lam f_headList_4854
      [(lam f_tailList_4855
         [(lam f_nullList_4856
            [(lam f_fstPair_4857
               [(lam f_sndPair_4858
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4853
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4746 (con integer 0))
                            (lam choose_data_case_4745 (con integer 1))
                            (lam choose_data_case_4744 (con integer 2))
                            (lam choose_data_case_4743 (con integer 3))
                            (lam choose_data_case_4742 (con integer 4))
                            (lam choose_data_case_4741 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4749
                             (force
                               [f_ifThenElse_4853
                                 [(builtin equalsInteger)
                                   [f_fstPair_4857 v3_ctx_pair_4749]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4752
                                      (force
                                        [f_ifThenElse_4853
                                          [f_nullList_4856 v3_ctx_fields_4752]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_144_4754
                                               [(lam D_TRANSACTION_4755
                                                  (force
                                                    [f_ifThenElse_4853
                                                      [f_nullList_4856
                                                        v3_shape_tail_144_4754]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_146_4757
                                                           [(lam D_REDEEMER_4758
                                                              (force
                                                                [f_ifThenElse_4853
                                                                  [f_nullList_4856
                                                                    v3_shape_tail_146_4757]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_148_4760
                                                                    [(lam SCRIPT_INFO_4761
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_148_4760]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4755
                                                                    (lam choose_data_case_4768
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4767
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4766
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4765
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4764
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4763
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4771
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4857
                                                                    v3_txinfo_pair_4771]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4774
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_txinfo_fields_4774]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_69_4776
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_69_4776]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_71_4778
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_71_4778]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_73_4780
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_73_4780]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_75_4782
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_75_4782]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_77_4784
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_77_4784]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_79_4786
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_79_4786]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_81_4788
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_81_4788]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_83_4790
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_83_4790]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_85_4792
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_85_4792]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_87_4794
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_87_4794]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_89_4796
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_89_4796]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_91_4798
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_91_4798]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_93_4800
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_93_4800]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_95_4802
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_95_4802]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_97_4804
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_97_4804]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_97_4804]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4761
                                                                    (lam choose_data_case_4813
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4812
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4811
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4810
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4809
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4808
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4816
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4857
                                                                    v3_si_pair_4816]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4819
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_si_fields_4819]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_48_4821
                                                                    [(lam CURRENT_SPENDING_UTXO_4822
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_48_4821]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_50_4824
                                                                    [(lam v3_maybeDatum_4825
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_50_4824]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4825
                                                                    (lam choose_data_case_4832
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4831
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4830
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4829
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4828
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4827
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4835
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4857
                                                                    v3_md_pair_4835]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4838
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_md_fields_4838]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_32_4840
                                                                    [(lam D_DATUM_4841
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [f_nullList_4856
                                                                    v3_shape_tail_32_4840]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sha2_256)
                                                                    (con bytestring #68656c6c6f)]
                                                                    [(builtin sha2_256)
                                                                    (con bytestring #68656c6c6f)]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sha3_256)
                                                                    (con bytestring #68656c6c6f)]
                                                                    [(builtin sha3_256)
                                                                    (con bytestring #68656c6c6f)]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [(builtin equalsByteString)
                                                                    [(builtin blake2b_256)
                                                                    (con bytestring #68656c6c6f)]
                                                                    [(builtin blake2b_256)
                                                                    (con bytestring #68656c6c6f)]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [(builtin equalsByteString)
                                                                    [(builtin blake2b_224)
                                                                    (con bytestring #68656c6c6f)]
                                                                    [(builtin blake2b_224)
                                                                    (con bytestring #68656c6c6f)]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4853
                                                                    [(builtin equalsByteString)
                                                                    [(builtin keccak_256)
                                                                    (con bytestring #68656c6c6f)]
                                                                    [(builtin keccak_256)
                                                                    (con bytestring #68656c6c6f)]]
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
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4854
                                                                    v3_md_fields_4838]])
                                                                    [f_tailList_4855
                                                                    v3_md_fields_4838]])]))
                                                                    [f_sndPair_4858
                                                                    v3_md_pair_4835]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4825]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4854
                                                                    v3_shape_tail_48_4821]])
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_48_4821]])]))
                                                                    [f_headList_4854
                                                                    v3_si_fields_4819]])
                                                                    [f_tailList_4855
                                                                    v3_si_fields_4819]])]))
                                                                    [f_sndPair_4858
                                                                    v3_si_pair_4816]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4761]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_95_4802]])]))
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_93_4800]])]))
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_91_4798]])]))
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_89_4796]])]))
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_87_4794]])]))
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_85_4792]])]))
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_83_4790]])]))
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_81_4788]])]))
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_79_4786]])]))
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_77_4784]])]))
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_75_4782]])]))
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_73_4780]])]))
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_71_4778]])]))
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_69_4776]])]))
                                                                    [f_tailList_4855
                                                                    v3_txinfo_fields_4774]])]))
                                                                    [f_sndPair_4858
                                                                    v3_txinfo_pair_4771]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4755]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4854
                                                                    v3_shape_tail_146_4757]])
                                                                    [f_tailList_4855
                                                                    v3_shape_tail_146_4757]])]))
                                                             [f_headList_4854
                                                               v3_shape_tail_144_4754]])
                                                          [f_tailList_4855
                                                            v3_shape_tail_144_4754]])]))
                                                 [f_headList_4854
                                                   v3_ctx_fields_4752]])
                                              [f_tailList_4855
                                                v3_ctx_fields_4752]])]))
                                     [f_sndPair_4858 v3_ctx_pair_4749]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])