(program 1.1.0
[(lam f_chooseData_6675
   [(lam factor_6676
      (lam ctx_0
        (case
          [factor_6676 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_6655
              (lam pv11_pair_b_6656
                (case
                  [(builtin equalsInteger) pv11_pair_a_6655 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_6656
                    (lam pv11_list_h_6673
                      (lam pv11_list_t_6674
                        (case
                          pv11_list_t_6674
                          (lam pv11_list_h_6671
                            (lam pv11_list_t_6672
                              (case
                                pv11_list_t_6672
                                (lam pv11_list_h_6669
                                  (lam pv11_list_t_6670
                                    (case
                                      pv11_list_t_6670
                                      (lam pv11_list_h_6667
                                        (lam pv11_list_t_6668 (error)))
                                      (case
                                        [factor_6676 pv11_list_h_6673]
                                        (error)
                                        (case
                                          [(builtin unConstrData)
                                            pv11_list_h_6673]
                                          (lam pv11_pair_a_6653
                                            (lam pv11_pair_b_6654
                                              (case
                                                [(builtin equalsInteger)
                                                  pv11_pair_a_6653
                                                  (con integer 0)]
                                                (error)
                                                (case
                                                  [(force (builtin nullList))
                                                    [(force (builtin tailList))
                                                      [(force
                                                         (builtin dropList))
                                                        (con integer 15)
                                                        pv11_pair_b_6654]]]
                                                  (error)
                                                  (case
                                                    [factor_6676
                                                      pv11_list_h_6669]
                                                    (error)
                                                    (case
                                                      [(builtin unConstrData)
                                                        pv11_list_h_6669]
                                                      (lam pv11_pair_a_6651
                                                        (lam pv11_pair_b_6652
                                                          (case
                                                            [(builtin equalsInteger)
                                                              pv11_pair_a_6651
                                                              (con integer 1)]
                                                            (error)
                                                            (case
                                                              pv11_pair_b_6652
                                                              (lam pv11_list_h_6665
                                                                (lam pv11_list_t_6666
                                                                  (case
                                                                    pv11_list_t_6666
                                                                    (lam pv11_list_h_6663
                                                                    (lam pv11_list_t_6664
                                                                    (case
                                                                    pv11_list_t_6664
                                                                    (lam pv11_list_h_6661
                                                                    (lam pv11_list_t_6662
                                                                    (error)))
                                                                    (case
                                                                    [factor_6676
                                                                    pv11_list_h_6665]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6665]
                                                                    (lam pv11_pair_a_6649
                                                                    (lam pv11_pair_b_6650
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6649
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_70_6585
                                                                    [(lam v3_pay_txid_56_6586
                                                                    [(lam v3_shape_tail_71_6587
                                                                    [(lam v3_pay_idx_57_6588
                                                                    (case
                                                                    v3_shape_tail_71_6587
                                                                    (lam pv11_list_h_6659
                                                                    (lam pv11_list_t_6660
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_6675
                                                                    v3_pay_txid_56_6586
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_6675
                                                                    v3_pay_idx_57_6588
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_38_6622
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
                                                                    pv11_list_h_6671]]]]]]]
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
                                                                    pv11_list_h_6671]]]]
                                                                    (con bytestring #424c535f5349475f424c53313233383147325f584d443a5348412d3235365f535357555f524f5f504f505f)]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (case
                                                                    [factor_6676
                                                                    pv11_list_h_6663]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6663]
                                                                    (lam pv11_pair_a_6647
                                                                    (lam pv11_pair_b_6648
                                                                    (case
                                                                    pv11_pair_b_6648
                                                                    (lam pv11_list_h_6657
                                                                    (lam pv11_list_t_6658
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_6658]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6647
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6647
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_70_6585]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_70_6585]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_6650]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_6650]]))))))))
                                                                    (error))))
                                                              (error))))))))))))))))
                                (error))))
                          (error))))
                    (error)))))))))
     (lam ctx_6677
       [f_chooseData_6675
         ctx_6677
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])