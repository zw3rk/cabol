(program 1.1.0
[(lam f_headList_8113
   [(lam f_tailList_8114
      [(lam f_chooseData_8115
         [(lam f_sndPair_8116
            [(lam factor_8117
               (lam ctx_0
                 (case
                   [factor_8117 ctx_0]
                   (error)
                   (case
                     [(builtin unConstrData) ctx_0]
                     (lam pv11_pair_a_8091
                       (lam pv11_pair_b_8092
                         (case
                           [(builtin equalsInteger)
                             pv11_pair_a_8091
                             (con integer 0)]
                           (error)
                           (case
                             pv11_pair_b_8092
                             (lam pv11_list_h_8111
                               (lam pv11_list_t_8112
                                 (case
                                   pv11_list_t_8112
                                   (lam pv11_list_h_8109
                                     (lam pv11_list_t_8110
                                       (case
                                         pv11_list_t_8110
                                         (lam pv11_list_h_8107
                                           (lam pv11_list_t_8108
                                             (case
                                               pv11_list_t_8108
                                               (lam pv11_list_h_8105
                                                 (lam pv11_list_t_8106 (error)))
                                               (case
                                                 [factor_8117 pv11_list_h_8111]
                                                 (error)
                                                 (case
                                                   [(builtin unConstrData)
                                                     pv11_list_h_8111]
                                                   (lam pv11_pair_a_8089
                                                     (lam pv11_pair_b_8090
                                                       (case
                                                         [(builtin equalsInteger)
                                                           pv11_pair_a_8089
                                                           (con integer 0)]
                                                         (error)
                                                         (case
                                                           [(force
                                                              (builtin nullList))
                                                             [f_tailList_8114
                                                               [(force
                                                                  (builtin dropList))
                                                                 (con integer 15)
                                                                 pv11_pair_b_8090]]]
                                                           (error)
                                                           (case
                                                             [factor_8117
                                                               pv11_list_h_8107]
                                                             (error)
                                                             (case
                                                               [(builtin unConstrData)
                                                                 pv11_list_h_8107]
                                                               (lam pv11_pair_a_8087
                                                                 (lam pv11_pair_b_8088
                                                                   (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_8087
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_8088
                                                                    (lam pv11_list_h_8103
                                                                    (lam pv11_list_t_8104
                                                                    (case
                                                                    pv11_list_t_8104
                                                                    (lam pv11_list_h_8101
                                                                    (lam pv11_list_t_8102
                                                                    (case
                                                                    pv11_list_t_8102
                                                                    (lam pv11_list_h_8099
                                                                    (lam pv11_list_t_8100
                                                                    (error)))
                                                                    (case
                                                                    [factor_8117
                                                                    pv11_list_h_8103]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_8103]
                                                                    (lam pv11_pair_a_8085
                                                                    (lam pv11_pair_b_8086
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_8085
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_93_8006
                                                                    [(lam v3_pay_txid_79_8007
                                                                    [(lam v3_shape_tail_94_8008
                                                                    [(lam v3_pay_idx_80_8009
                                                                    (case
                                                                    v3_shape_tail_94_8008
                                                                    (lam pv11_list_h_8097
                                                                    (lam pv11_list_t_8098
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_8115
                                                                    v3_pay_txid_79_8007
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_8115
                                                                    v3_pay_idx_80_8009
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_8117
                                                                    pv11_list_h_8101]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_8101]
                                                                    (lam pv11_pair_a_8083
                                                                    (lam pv11_pair_b_8084
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_8083
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_8084
                                                                    (lam pv11_list_h_8095
                                                                    (lam pv11_list_t_8096
                                                                    [(lam GROTH_DATUM_8041
                                                                    (case
                                                                    pv11_list_t_8096
                                                                    (lam pv11_list_h_8093
                                                                    (lam pv11_list_t_8094
                                                                    (error)))
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    (case
                                                                    [(builtin bls12_381_finalVerify)
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    [(builtin unBData)
                                                                    [f_headList_8113
                                                                    [f_tailList_8114
                                                                    [f_sndPair_8116
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_8109]]]]]]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    [(builtin unBData)
                                                                    [f_headList_8113
                                                                    [f_tailList_8114
                                                                    [f_tailList_8114
                                                                    [f_sndPair_8116
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_8109]]]]]]]]
                                                                    [(builtin bls12_381_mulMlResult)
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    (con bytestring #93e02b6052719f607dacd3a088274f65596bd0d09920b61ab5da61bbdc7f5049334cf11213945d57e5ac7d055d042b7e024aa2b2f08f0a91260805272dc51051c6e47ad4fa403b02b4510b647ae3d1770bac0326a805bbefd48056c8c121bdb8)]]
                                                                    [(builtin bls12_381_mulMlResult)
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_add)
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #a572cbea904d67468808c8eb50a9450c9721db309128012543902d0ac358a62ae28f75bb8f1c7c42c39a8c5529bf0f4e)]
                                                                    [(builtin bls12_381_G1_scalarMul)
                                                                    [(builtin unIData)
                                                                    [f_headList_8113
                                                                    [f_sndPair_8116
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_8109]]]]
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #ac9b60d5afcbd5663a8a44b7c5a02f19e9a77ab0a35bd65809bb5c67ec582c897feb04decc694b13e08587f3ff9b5b60)]]]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    (con bytestring #89380275bbc8e5dcea7dc4dd7e0550ff2ac480905396eda55062650f8d251c96eb480673937cc6d9d6a44aaa56ca66dc122915c824a0857e2ee414a3dccb23ae691ae54329781315a0c75df1c04d6d7a50a030fc866f09d516020ef82324afae)]]
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    [(builtin unBData)
                                                                    [f_headList_8113
                                                                    [f_tailList_8114
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 2)
                                                                    [f_sndPair_8116
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_8109]]]]]]]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    (con bytestring #8d0273f6bf31ed37c3b8d68083ec3d8e20b5f2cc170fa24b9b5be35b34ed013f9a921f1cad1644d4bdb14674247234c8049cd1dbb2d2c3581e54c088135fef36505a6823d61b859437bfc79b617030dc8b40e32bad1fa85b9c0f368af6d38d3c)]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))])))
                                                                    [f_headList_8113
                                                                    pv11_pair_b_8084]]))
                                                                    (error)))))))))))
                                                                    [f_headList_8113
                                                                    v3_shape_tail_93_8006]])
                                                                    [f_tailList_8114
                                                                    v3_shape_tail_93_8006]])
                                                                    [f_headList_8113
                                                                    pv11_pair_b_8086]])
                                                                    [f_tailList_8114
                                                                    pv11_pair_b_8086]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                         (error))))
                                   (error))))
                             (error)))))))))
              (lam ctx_8118
                [f_chooseData_8115
                  ctx_8118
                  (con bool True)
                  (con bool False)
                  (con bool False)
                  (con bool False)
                  (con bool False)])])
           (force (force (builtin sndPair)))])
        (force (builtin chooseData))])
     (force (builtin tailList))])
  (force (builtin headList))])