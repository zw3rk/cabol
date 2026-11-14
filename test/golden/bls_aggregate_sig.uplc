(program 1.1.0
[(lam f_chooseData_6743
   [(lam factor_6744
      (lam ctx_0
        (case
          [factor_6744 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_6723
              (lam pv11_pair_b_6724
                (case
                  [(builtin equalsInteger) pv11_pair_a_6723 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_6724
                    (lam pv11_list_h_6741
                      (lam pv11_list_t_6742
                        (case
                          pv11_list_t_6742
                          (lam pv11_list_h_6739
                            (lam pv11_list_t_6740
                              (case
                                pv11_list_t_6740
                                (lam pv11_list_h_6737
                                  (lam pv11_list_t_6738
                                    (case
                                      pv11_list_t_6738
                                      (lam pv11_list_h_6735
                                        (lam pv11_list_t_6736 (error)))
                                      (case
                                        [factor_6744 pv11_list_h_6741]
                                        (error)
                                        (case
                                          [(builtin unConstrData)
                                            pv11_list_h_6741]
                                          (lam pv11_pair_a_6721
                                            (lam pv11_pair_b_6722
                                              (case
                                                [(builtin equalsInteger)
                                                  pv11_pair_a_6721
                                                  (con integer 0)]
                                                (error)
                                                (case
                                                  [(force (builtin nullList))
                                                    [(force (builtin tailList))
                                                      [(force
                                                         (builtin dropList))
                                                        (con integer 15)
                                                        pv11_pair_b_6722]]]
                                                  (error)
                                                  (case
                                                    [factor_6744
                                                      pv11_list_h_6737]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_6737]
                                                      (lam pv11_pair_a_6719
                                                        (lam pv11_pair_b_6720
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_6719
                                                              (con integer 1)]
                                                            (error)
                                                            (case
                                                              pv11_pair_b_6720
                                                              (lam pv11_list_h_6733
                                                                (lam pv11_list_t_6734
                                                                  (case
                                                                    pv11_list_t_6734
                                                                    (lam pv11_list_h_6731
                                                                    (lam pv11_list_t_6732
                                                                    (case
                                                                    pv11_list_t_6732
                                                                    (lam pv11_list_h_6729
                                                                    (lam pv11_list_t_6730
                                                                    (error)))
                                                                    (case
                                                                    [factor_6744
                                                                    pv11_list_h_6733]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6733]
                                                                    (lam pv11_pair_a_6717
                                                                    (lam pv11_pair_b_6718
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6717
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_71_6652
                                                                    [(lam v3_pay_txid_57_6653
                                                                    [(lam v3_shape_tail_72_6654
                                                                    [(lam v3_pay_idx_58_6655
                                                                    (case
                                                                    v3_shape_tail_72_6654
                                                                    (lam pv11_list_h_6727
                                                                    (lam pv11_list_t_6728
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_6743
                                                                    v3_pay_txid_57_6653
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_6743
                                                                    v3_pay_idx_58_6655
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam k_shared_k_l95_maybe_join_38_6698
                                                                    (case
                                                                    [factor_6744
                                                                    pv11_list_h_6731]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6731]
                                                                    (lam pv11_pair_a_6715
                                                                    (lam pv11_pair_b_6716
                                                                    (case
                                                                    pv11_pair_b_6716
                                                                    (lam pv11_list_h_6725
                                                                    (lam pv11_list_t_6726
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_6726]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6715
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [k_shared_k_l95_maybe_join_38_6698
                                                                    (con unit ())]))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6715
                                                                    (con integer 1)]
                                                                    (error)
                                                                    [k_shared_k_l95_maybe_join_38_6698
                                                                    (con unit ())])))))))
                                                                    (lam v3_maybe_join_unit_39_6673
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
                                                                    pv11_list_h_6739]]]]]]]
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
                                                                    pv11_list_h_6739]]]]
                                                                    (con bytestring #424c535f5349475f424c53313233383147325f584d443a5348412d3235365f535357555f524f5f504f505f)]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_71_6652]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_71_6652]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_6718]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_6718]]))))))))
                                                                    (error))))
                                                              (error))))))))))))))))
                                (error))))
                          (error))))
                    (error)))))))))
     (lam ctx_6745
       [f_chooseData_6743
         ctx_6745
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])