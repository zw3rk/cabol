(program 1.1.0
[(lam f_headList_7776
   [(lam f_tailList_7777
      [(lam f_chooseData_7778
         [(lam f_sndPair_7779
            [(lam factor_7780
               (lam ctx_0
                 (case
                   [factor_7780 ctx_0]
                   (error)
                   (case
                     [(builtin unConstrData) ctx_0]
                     (lam pv11_pair_a_7756
                       (lam pv11_pair_b_7757
                         (case
                           [(builtin equalsInteger)
                             pv11_pair_a_7756
                             (con integer 0)]
                           (error)
                           (case
                             pv11_pair_b_7757
                             (lam pv11_list_h_7774
                               (lam pv11_list_t_7775
                                 (case
                                   pv11_list_t_7775
                                   (lam pv11_list_h_7772
                                     (lam pv11_list_t_7773
                                       (case
                                         pv11_list_t_7773
                                         (lam pv11_list_h_7770
                                           (lam pv11_list_t_7771
                                             (case
                                               pv11_list_t_7771
                                               (lam pv11_list_h_7768
                                                 (lam pv11_list_t_7769 (error)))
                                               (case
                                                 [factor_7780 pv11_list_h_7774]
                                                 (error)
                                                 (case
                                                   [(builtin unConstrData)
                                                     pv11_list_h_7774]
                                                   (lam pv11_pair_a_7754
                                                     (lam pv11_pair_b_7755
                                                       (case
                                                         [(builtin equalsInteger)
                                                           pv11_pair_a_7754
                                                           (con integer 0)]
                                                         (error)
                                                         (case
                                                           [(force
                                                              (builtin nullList))
                                                             [f_tailList_7777
                                                               [(force
                                                                  (builtin dropList))
                                                                 (con integer 15)
                                                                 pv11_pair_b_7755]]]
                                                           (error)
                                                           (case
                                                             [factor_7780
                                                               pv11_list_h_7770]
                                                             (error)
                                                             (case
                                                               [(builtin unConstrData)
                                                                 pv11_list_h_7770]
                                                               (lam pv11_pair_a_7752
                                                                 (lam pv11_pair_b_7753
                                                                   (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_7752
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_7753
                                                                    (lam pv11_list_h_7766
                                                                    (lam pv11_list_t_7767
                                                                    (case
                                                                    pv11_list_t_7767
                                                                    (lam pv11_list_h_7764
                                                                    (lam pv11_list_t_7765
                                                                    (case
                                                                    pv11_list_t_7765
                                                                    (lam pv11_list_h_7762
                                                                    (lam pv11_list_t_7763
                                                                    (error)))
                                                                    (case
                                                                    [factor_7780
                                                                    pv11_list_h_7766]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_7766]
                                                                    (lam pv11_pair_a_7750
                                                                    (lam pv11_pair_b_7751
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_7750
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_95_7670
                                                                    [(lam v3_pay_txid_81_7671
                                                                    [(lam v3_shape_tail_96_7672
                                                                    [(lam v3_pay_idx_82_7673
                                                                    (case
                                                                    v3_shape_tail_96_7672
                                                                    (lam pv11_list_h_7760
                                                                    (lam pv11_list_t_7761
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_7778
                                                                    v3_pay_txid_81_7671
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_7778
                                                                    v3_pay_idx_82_7673
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    [(lam v3_maybe_ignore_unit_63_7707
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    (case
                                                                    [(builtin bls12_381_finalVerify)
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    [(builtin unBData)
                                                                    [f_headList_7776
                                                                    [f_tailList_7777
                                                                    [f_sndPair_7779
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_7772]]]]]]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    [(builtin unBData)
                                                                    [f_headList_7776
                                                                    [f_tailList_7777
                                                                    [f_tailList_7777
                                                                    [f_sndPair_7779
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_7772]]]]]]]]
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
                                                                    [f_headList_7776
                                                                    [f_sndPair_7779
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_7772]]]]
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #ac9b60d5afcbd5663a8a44b7c5a02f19e9a77ab0a35bd65809bb5c67ec582c897feb04decc694b13e08587f3ff9b5b60)]]]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    (con bytestring #89380275bbc8e5dcea7dc4dd7e0550ff2ac480905396eda55062650f8d251c96eb480673937cc6d9d6a44aaa56ca66dc122915c824a0857e2ee414a3dccb23ae691ae54329781315a0c75df1c04d6d7a50a030fc866f09d516020ef82324afae)]]
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    [(builtin unBData)
                                                                    [f_headList_7776
                                                                    [f_tailList_7777
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 2)
                                                                    [f_sndPair_7779
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_7772]]]]]]]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    (con bytestring #8d0273f6bf31ed37c3b8d68083ec3d8e20b5f2cc170fa24b9b5be35b34ed013f9a921f1cad1644d4bdb14674247234c8049cd1dbb2d2c3581e54c088135fef36505a6823d61b859437bfc79b617030dc8b40e32bad1fa85b9c0f368af6d38d3c)]]]]]
                                                                    (con bool True)
                                                                    (con bool False))
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (case
                                                                    [factor_7780
                                                                    pv11_list_h_7764]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_7764]
                                                                    (lam pv11_pair_a_7748
                                                                    (lam pv11_pair_b_7749
                                                                    (case
                                                                    pv11_pair_b_7749
                                                                    (lam pv11_list_h_7758
                                                                    (lam pv11_list_t_7759
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    pv11_list_t_7759]
                                                                    (error)
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_7748
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (con unit ())))))
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_7748
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (con unit ())))))))]))))
                                                                    [f_headList_7776
                                                                    v3_shape_tail_95_7670]])
                                                                    [f_tailList_7777
                                                                    v3_shape_tail_95_7670]])
                                                                    [f_headList_7776
                                                                    pv11_pair_b_7751]])
                                                                    [f_tailList_7777
                                                                    pv11_pair_b_7751]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                         (error))))
                                   (error))))
                             (error)))))))))
              (lam ctx_7781
                [f_chooseData_7778
                  ctx_7781
                  (con bool True)
                  (con bool False)
                  (con bool False)
                  (con bool False)
                  (con bool False)])])
           (force (force (builtin sndPair)))])
        (force (builtin chooseData))])
     (force (builtin tailList))])
  (force (builtin headList))])