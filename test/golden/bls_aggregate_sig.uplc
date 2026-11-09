(program 1.1.0
[(lam f_chooseData_6852
   [(lam factor_6853
      (lam ctx_0
        (case
          [factor_6853 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_6830
              (lam pv11_pair_b_6831
                (case
                  [(builtin equalsInteger) pv11_pair_a_6830 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_6831
                    (lam pv11_list_h_6850
                      (lam pv11_list_t_6851
                        (case
                          pv11_list_t_6851
                          (lam pv11_list_h_6848
                            (lam pv11_list_t_6849
                              (case
                                pv11_list_t_6849
                                (lam pv11_list_h_6846
                                  (lam pv11_list_t_6847
                                    (case
                                      pv11_list_t_6847
                                      (lam pv11_list_h_6844
                                        (lam pv11_list_t_6845 (error)))
                                      (case
                                        [factor_6853 pv11_list_h_6850]
                                        (error)
                                        (case
                                          [(builtin unConstrData)
                                            pv11_list_h_6850]
                                          (lam pv11_pair_a_6828
                                            (lam pv11_pair_b_6829
                                              (case
                                                [(builtin equalsInteger)
                                                  pv11_pair_a_6828
                                                  (con integer 0)]
                                                (error)
                                                (case
                                                  [(force (builtin nullList))
                                                    [(force (builtin tailList))
                                                      [(force
                                                         (builtin dropList))
                                                        (con integer 15)
                                                        pv11_pair_b_6829]]]
                                                  (error)
                                                  (case
                                                    [factor_6853
                                                      pv11_list_h_6846]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_6846]
                                                      (lam pv11_pair_a_6826
                                                        (lam pv11_pair_b_6827
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_6826
                                                              (con integer 1)]
                                                            (error)
                                                            (case
                                                              pv11_pair_b_6827
                                                              (lam pv11_list_h_6842
                                                                (lam pv11_list_t_6843
                                                                  (case
                                                                    pv11_list_t_6843
                                                                    (lam pv11_list_h_6840
                                                                    (lam pv11_list_t_6841
                                                                    (case
                                                                    pv11_list_t_6841
                                                                    (lam pv11_list_h_6838
                                                                    (lam pv11_list_t_6839
                                                                    (error)))
                                                                    (case
                                                                    [factor_6853
                                                                    pv11_list_h_6842]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6842]
                                                                    (lam pv11_pair_a_6824
                                                                    (lam pv11_pair_b_6825
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6824
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_68_6761
                                                                    [(lam v3_pay_txid_54_6762
                                                                    [(lam v3_shape_tail_69_6763
                                                                    [(lam v3_pay_idx_55_6764
                                                                    (case
                                                                    v3_shape_tail_69_6763
                                                                    (lam pv11_list_h_6836
                                                                    (lam pv11_list_t_6837
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_6852
                                                                    v3_pay_txid_54_6762
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_6852
                                                                    v3_pay_idx_55_6764
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_6853
                                                                    pv11_list_h_6840]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6840]
                                                                    (lam pv11_pair_a_6822
                                                                    (lam pv11_pair_b_6823
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6822
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_6823
                                                                    (lam pv11_list_h_6834
                                                                    (lam pv11_list_t_6835
                                                                    [(lam BLS_DATUM_6796
                                                                    (case
                                                                    pv11_list_t_6835
                                                                    (lam pv11_list_h_6832
                                                                    (lam pv11_list_t_6833
                                                                    (error)))
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    (case
                                                                    [(builtin bls12_381_finalVerify)
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    [(builtin unBData)
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (builtin tailList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6848]]]]]]]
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
                                                                    [(force
                                                                    (builtin headList))
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6848]]]]
                                                                    (con bytestring #424c535f5349475f424c53313233383147325f584d443a5348412d3235365f535357555f524f5f504f505f)]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))])))
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_6823]]))
                                                                    (error)))))))))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_68_6761]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_68_6761]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_6825]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_6825]]))))))))
                                                                    (error))))
                                                              (error))))))))))))))))
                                (error))))
                          (error))))
                    (error)))))))))
     (lam ctx_6854
       [f_chooseData_6852
         ctx_6854
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])