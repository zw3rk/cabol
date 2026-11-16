(program 1.1.0
[(lam f_headList_6823
   [(lam f_chooseData_6824
      [(lam f_sndPair_6825
         [(lam factor_6832
            [(lam factor_6830
               [(lam factor_6828
                  [(lam factor_6826
                     (lam ctx_0
                       (case
                         [factor_6830 ctx_0]
                         (error)
                         (case
                           [(builtin unConstrData) ctx_0]
                           (lam pv11_pair_a_6803
                             (lam pv11_pair_b_6804
                               (case
                                 [(builtin equalsInteger)
                                   pv11_pair_a_6803
                                   (con integer 0)]
                                 (error)
                                 (case
                                   pv11_pair_b_6804
                                   (lam pv11_list_h_6821
                                     (lam pv11_list_t_6822
                                       (case
                                         pv11_list_t_6822
                                         (lam pv11_list_h_6819
                                           (lam pv11_list_t_6820
                                             (case
                                               pv11_list_t_6820
                                               (lam pv11_list_h_6817
                                                 (lam pv11_list_t_6818
                                                   (case
                                                     pv11_list_t_6818
                                                     (lam pv11_list_h_6815
                                                       (lam pv11_list_t_6816
                                                         (error)))
                                                     (case
                                                       [factor_6830
                                                         pv11_list_h_6821]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_6821]
                                                         (lam pv11_pair_a_6801
                                                           (lam pv11_pair_b_6802
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_6801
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
                                                                    pv11_pair_b_6802]]]
                                                                 (error)
                                                                 (case
                                                                   [factor_6830
                                                                    pv11_list_h_6817]
                                                                   (error)
                                                                   (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6817]
                                                                    (lam pv11_pair_a_6799
                                                                    (lam pv11_pair_b_6800
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6799
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_6800
                                                                    (lam pv11_list_h_6813
                                                                    (lam pv11_list_t_6814
                                                                    (case
                                                                    pv11_list_t_6814
                                                                    (lam pv11_list_h_6811
                                                                    (lam pv11_list_t_6812
                                                                    (case
                                                                    pv11_list_t_6812
                                                                    (lam pv11_list_h_6809
                                                                    (lam pv11_list_t_6810
                                                                    (error)))
                                                                    (case
                                                                    [factor_6830
                                                                    pv11_list_h_6813]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6813]
                                                                    (lam pv11_pair_a_6797
                                                                    (lam pv11_pair_b_6798
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6797
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_74_6731
                                                                    [(lam v3_pay_txid_60_6732
                                                                    [(lam v3_shape_tail_75_6733
                                                                    [(lam v3_pay_idx_61_6734
                                                                    (case
                                                                    v3_shape_tail_75_6733
                                                                    (lam pv11_list_h_6807
                                                                    (lam pv11_list_t_6808
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_6824
                                                                    v3_pay_txid_60_6732
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_6824
                                                                    v3_pay_idx_61_6734
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_42_6768
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    (case
                                                                    [(builtin bls12_381_finalVerify)
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_scalarMul)
                                                                    [(builtin unIData)
                                                                    [f_headList_6823
                                                                    [f_sndPair_6825
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6819]]]]
                                                                    [factor_6828
                                                                    (con unit ())]]
                                                                    [(builtin bls12_381_G2_scalarMul)
                                                                    [factor_6832
                                                                    pv11_list_h_6819]
                                                                    [factor_6826
                                                                    (con unit ())]]]
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_scalarMul)
                                                                    [factor_6832
                                                                    pv11_list_h_6819]
                                                                    [factor_6828
                                                                    (con unit ())]]
                                                                    [(builtin bls12_381_G2_scalarMul)
                                                                    [(builtin unIData)
                                                                    [f_headList_6823
                                                                    [f_sndPair_6825
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6819]]]]
                                                                    [factor_6826
                                                                    (con unit ())]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (case
                                                                    [factor_6830
                                                                    pv11_list_h_6811]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_6811]
                                                                    (lam pv11_pair_a_6795
                                                                    (lam pv11_pair_b_6796
                                                                    (case
                                                                    pv11_pair_b_6796
                                                                    (lam pv11_list_h_6805
                                                                    (lam pv11_list_t_6806
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_6806]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6795
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6795
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [f_headList_6823
                                                                    v3_shape_tail_74_6731]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_74_6731]])
                                                                    [f_headList_6823
                                                                    pv11_pair_b_6798]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_6798]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                               (error))))
                                         (error))))
                                   (error)))))))))
                    (lam factor_arg_6827
                      [(builtin bls12_381_G2_uncompress)
                        (con bytestring #93e02b6052719f607dacd3a088274f65596bd0d09920b61ab5da61bbdc7f5049334cf11213945d57e5ac7d055d042b7e024aa2b2f08f0a91260805272dc51051c6e47ad4fa403b02b4510b647ae3d1770bac0326a805bbefd48056c8c121bdb8)])])
                 (lam factor_arg_6829
                   [(builtin bls12_381_G1_uncompress)
                     (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)])])
              (lam ctx_6831
                [f_chooseData_6824
                  ctx_6831
                  (con bool True)
                  (con bool False)
                  (con bool False)
                  (con bool False)
                  (con bool False)])])
           (lam pv11_list_h_6833
             [(builtin unIData)
               [f_headList_6823
                 [(force (builtin tailList))
                   [f_sndPair_6825 [(builtin unConstrData) pv11_list_h_6833]]]]])])
        (force (force (builtin sndPair)))])
     (force (builtin chooseData))])
  (force (builtin headList))])