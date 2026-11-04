(program 1.1.0
[(lam f_headList_7020
   [(lam f_chooseData_7021
      [(lam f_sndPair_7022
         [(lam factor_7029
            [(lam factor_7027
               [(lam factor_7025
                  [(lam factor_7023
                     (lam ctx_0
                       (case
                         [factor_7027 ctx_0]
                         (error)
                         (case
                           [(builtin unConstrData) ctx_0]
                           (lam pv11_pair_a_6998
                             (lam pv11_pair_b_6999
                               (case
                                 [(builtin equalsInteger)
                                   pv11_pair_a_6998
                                   (con integer 0)]
                                 (error)
                                 (case
                                   pv11_pair_b_6999
                                   (lam pv11_list_h_7018
                                     (lam pv11_list_t_7019
                                       (case
                                         pv11_list_t_7019
                                         (lam pv11_list_h_7016
                                           (lam pv11_list_t_7017
                                             (case
                                               pv11_list_t_7017
                                               (lam pv11_list_h_7014
                                                 (lam pv11_list_t_7015
                                                   (case
                                                     pv11_list_t_7015
                                                     (lam pv11_list_h_7012
                                                       (lam pv11_list_t_7013
                                                         (error)))
                                                     (case
                                                       [factor_7027
                                                         pv11_list_h_7018]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_7018]
                                                         (lam pv11_pair_a_6996
                                                           (lam pv11_pair_b_6997
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_6996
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
                                                                    pv11_pair_b_6997]]]
                                                                 (error)
                                                                 (case
                                                                   [factor_7027
                                                                    pv11_list_h_7014]
                                                                   (error)
                                                                   (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_7014]
                                                                    (lam pv11_pair_a_6994
                                                                    (lam pv11_pair_b_6995
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6994
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_6995
                                                                    (lam pv11_list_h_7010
                                                                    (lam pv11_list_t_7011
                                                                    (case
                                                                    pv11_list_t_7011
                                                                    (lam pv11_list_h_7008
                                                                    (lam pv11_list_t_7009
                                                                    (case
                                                                    pv11_list_t_7009
                                                                    (lam pv11_list_h_7006
                                                                    (lam pv11_list_t_7007
                                                                    (error)))
                                                                    (case
                                                                    [factor_7027
                                                                    pv11_list_h_7010]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_7010]
                                                                    (lam pv11_pair_a_6992
                                                                    (lam pv11_pair_b_6993
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6992
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_72_6927
                                                                    [(lam v3_pay_txid_58_6928
                                                                    [(lam v3_shape_tail_73_6929
                                                                    [(lam v3_pay_idx_59_6930
                                                                    (case
                                                                    v3_shape_tail_73_6929
                                                                    (lam pv11_list_h_7004
                                                                    (lam pv11_list_t_7005
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_7021
                                                                    v3_pay_txid_58_6928
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_7021
                                                                    v3_pay_idx_59_6930
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_7027
                                                                    pv11_list_h_7008]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_7008]
                                                                    (lam pv11_pair_a_6990
                                                                    (lam pv11_pair_b_6991
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_6990
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_6991
                                                                    (lam pv11_list_h_7002
                                                                    (lam pv11_list_t_7003
                                                                    [(lam BLS_DATUM_6962
                                                                    (case
                                                                    pv11_list_t_7003
                                                                    (lam pv11_list_h_7000
                                                                    (lam pv11_list_t_7001
                                                                    (error)))
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    (case
                                                                    [(builtin bls12_381_finalVerify)
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_scalarMul)
                                                                    [(builtin unIData)
                                                                    [f_headList_7020
                                                                    [f_sndPair_7022
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_7016]]]]
                                                                    [factor_7025
                                                                    (con unit ())]]
                                                                    [(builtin bls12_381_G2_scalarMul)
                                                                    [factor_7029
                                                                    pv11_list_h_7016]
                                                                    [factor_7023
                                                                    (con unit ())]]]
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_scalarMul)
                                                                    [factor_7029
                                                                    pv11_list_h_7016]
                                                                    [factor_7025
                                                                    (con unit ())]]
                                                                    [(builtin bls12_381_G2_scalarMul)
                                                                    [(builtin unIData)
                                                                    [f_headList_7020
                                                                    [f_sndPair_7022
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_7016]]]]
                                                                    [factor_7023
                                                                    (con unit ())]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))])))
                                                                    [f_headList_7020
                                                                    pv11_pair_b_6991]]))
                                                                    (error)))))))))))
                                                                    [f_headList_7020
                                                                    v3_shape_tail_72_6927]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_72_6927]])
                                                                    [f_headList_7020
                                                                    pv11_pair_b_6993]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_6993]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                               (error))))
                                         (error))))
                                   (error)))))))))
                    (lam factor_arg_7024
                      [(builtin bls12_381_G2_uncompress)
                        (con bytestring #93e02b6052719f607dacd3a088274f65596bd0d09920b61ab5da61bbdc7f5049334cf11213945d57e5ac7d055d042b7e024aa2b2f08f0a91260805272dc51051c6e47ad4fa403b02b4510b647ae3d1770bac0326a805bbefd48056c8c121bdb8)])])
                 (lam factor_arg_7026
                   [(builtin bls12_381_G1_uncompress)
                     (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)])])
              (lam ctx_7028
                [f_chooseData_7021
                  ctx_7028
                  (con bool True)
                  (con bool False)
                  (con bool False)
                  (con bool False)
                  (con bool False)])])
           (lam pv11_list_h_7030
             [(builtin unIData)
               [f_headList_7020
                 [(force (builtin tailList))
                   [f_sndPair_7022 [(builtin unConstrData) pv11_list_h_7030]]]]])])
        (force (force (builtin sndPair)))])
     (force (builtin chooseData))])
  (force (builtin headList))])