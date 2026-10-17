(program 1.1.0
[(lam f_ifThenElse_5929
   [(lam f_headList_5930
      [(lam f_tailList_5931
         [(lam f_nullList_5932
            [(lam f_fstPair_5933
               [(lam f_sndPair_5934
                  (lam ctx_0
                    (force
                      [f_ifThenElse_5929
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_5808 (con integer 0))
                            (lam choose_data_case_5807 (con integer 1))
                            (lam choose_data_case_5806 (con integer 2))
                            (lam choose_data_case_5805 (con integer 3))
                            (lam choose_data_case_5804 (con integer 4))
                            (lam choose_data_case_5803 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_5811
                             (force
                               [f_ifThenElse_5929
                                 [(builtin equalsInteger)
                                   [f_fstPair_5933 v3_ctx_pair_5811]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_5814
                                      (force
                                        [f_ifThenElse_5929
                                          [f_nullList_5932 v3_ctx_fields_5814]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_151_5816
                                               [(lam BLS_TRANSACTION_5817
                                                  (force
                                                    [f_ifThenElse_5929
                                                      [f_nullList_5932
                                                        v3_shape_tail_151_5816]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_153_5819
                                                           [(lam BLS_REDEEMER_5820
                                                              (force
                                                                [f_ifThenElse_5929
                                                                  [f_nullList_5932
                                                                    v3_shape_tail_153_5819]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_155_5822
                                                                    [(lam SCRIPT_INFO_5823
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_155_5822]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    BLS_TRANSACTION_5817
                                                                    (lam choose_data_case_5830
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5829
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5828
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5827
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5826
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5825
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_5833
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5933
                                                                    v3_txinfo_pair_5833]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5836
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_txinfo_fields_5836]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_76_5838
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_76_5838]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_78_5840
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_78_5840]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_5842
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_80_5842]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_5844
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_82_5844]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_5846
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_84_5846]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_86_5848
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_86_5848]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_88_5850
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_88_5850]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_5852
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_90_5852]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_92_5854
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_92_5854]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_94_5856
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_94_5856]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_96_5858
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_96_5858]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_98_5860
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_98_5860]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_100_5862
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_100_5862]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_102_5864
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_102_5864]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_104_5866
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_104_5866]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_104_5866]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5823
                                                                    (lam choose_data_case_5875
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5874
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5873
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5872
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5871
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5870
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5878
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5933
                                                                    v3_si_pair_5878]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_5881
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_si_fields_5881]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_55_5883
                                                                    [(lam CURRENT_SPENDING_UTXO_5884
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_55_5883]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_57_5886
                                                                    [(lam v3_maybeDatum_5887
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_57_5886]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_5887
                                                                    (lam choose_data_case_5894
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5893
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5892
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5891
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5890
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5889
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_5897
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5933
                                                                    v3_md_pair_5897]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_5900
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_md_fields_5900]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_39_5902
                                                                    [(lam BLS_DATUM_5903
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [f_nullList_5932
                                                                    v3_shape_tail_39_5902]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    (force
                                                                    [f_ifThenElse_5929
                                                                    [(builtin bls12_381_finalVerify)
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    [(builtin unBData)
                                                                    [f_headList_5930
                                                                    [f_tailList_5931
                                                                    [f_sndPair_5934
                                                                    [(builtin unConstrData)
                                                                    BLS_REDEEMER_5820]]]]]]]
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_add)
                                                                    [(builtin bls12_381_G1_add)
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #9560b19e72ba4cfbfbd70f9f0520266e56b66867cc121e717f9bb7c948d70f4b5ff2f887723c8cfeaad848484ff6a630)]
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #957467ef01661798515186269581fd323fc8fd8fb05215d6944b2f2e742400c92778fe84fd1347b97f4159be4451966b)]]
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #b5c232890a833355c7f53d6189ba790c5bf90cc1ba28b5c5e21c83b66dea2581d5c4f28ddd40ef4d57da5fdb8d0e60c4)]]
                                                                    [(builtin bls12_381_G2_hashToGroup)
                                                                    [(builtin unBData)
                                                                    [f_headList_5930
                                                                    [f_sndPair_5934
                                                                    [(builtin unConstrData)
                                                                    BLS_REDEEMER_5820]]]]
                                                                    (con bytestring #424c535f5349475f424c53313233383147325f584d443a5348412d3235365f535357555f524f5f504f505f)]]]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5930
                                                                    v3_md_fields_5900]])
                                                                    [f_tailList_5931
                                                                    v3_md_fields_5900]])]))
                                                                    [f_sndPair_5934
                                                                    v3_md_pair_5897]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_5887]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5930
                                                                    v3_shape_tail_55_5883]])
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_55_5883]])]))
                                                                    [f_headList_5930
                                                                    v3_si_fields_5881]])
                                                                    [f_tailList_5931
                                                                    v3_si_fields_5881]])]))
                                                                    [f_sndPair_5934
                                                                    v3_si_pair_5878]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5823]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_102_5864]])]))
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_100_5862]])]))
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_98_5860]])]))
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_96_5858]])]))
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_94_5856]])]))
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_92_5854]])]))
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_90_5852]])]))
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_88_5850]])]))
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_86_5848]])]))
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_84_5846]])]))
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_82_5844]])]))
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_80_5842]])]))
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_78_5840]])]))
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_76_5838]])]))
                                                                    [f_tailList_5931
                                                                    v3_txinfo_fields_5836]])]))
                                                                    [f_sndPair_5934
                                                                    v3_txinfo_pair_5833]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    BLS_TRANSACTION_5817]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5930
                                                                    v3_shape_tail_153_5819]])
                                                                    [f_tailList_5931
                                                                    v3_shape_tail_153_5819]])]))
                                                             [f_headList_5930
                                                               v3_shape_tail_151_5816]])
                                                          [f_tailList_5931
                                                            v3_shape_tail_151_5816]])]))
                                                 [f_headList_5930
                                                   v3_ctx_fields_5814]])
                                              [f_tailList_5931
                                                v3_ctx_fields_5814]])]))
                                     [f_sndPair_5934 v3_ctx_pair_5811]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])