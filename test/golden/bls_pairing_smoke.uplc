(program 1.1.0
[(lam f_ifThenElse_6099
   [(lam f_headList_6100
      [(lam f_tailList_6101
         [(lam f_nullList_6102
            [(lam f_fstPair_6103
               [(lam f_sndPair_6104
                  (lam ctx_0
                    (force
                      [f_ifThenElse_6099
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_5976 (con integer 0))
                            (lam choose_data_case_5975 (con integer 1))
                            (lam choose_data_case_5974 (con integer 2))
                            (lam choose_data_case_5973 (con integer 3))
                            (lam choose_data_case_5972 (con integer 4))
                            (lam choose_data_case_5971 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_5979
                             (force
                               [f_ifThenElse_6099
                                 [(builtin equalsInteger)
                                   [f_fstPair_6103 v3_ctx_pair_5979]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_5982
                                      (force
                                        [f_ifThenElse_6099
                                          [f_nullList_6102 v3_ctx_fields_5982]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_155_5984
                                               [(lam BLS_TRANSACTION_5985
                                                  (force
                                                    [f_ifThenElse_6099
                                                      [f_nullList_6102
                                                        v3_shape_tail_155_5984]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_157_5987
                                                           [(lam BLS_REDEEMER_5988
                                                              (force
                                                                [f_ifThenElse_6099
                                                                  [f_nullList_6102
                                                                    v3_shape_tail_157_5987]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_159_5990
                                                                    [(lam SCRIPT_INFO_5991
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_159_5990]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    BLS_TRANSACTION_5985
                                                                    (lam choose_data_case_5998
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5997
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5996
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5995
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5994
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5993
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_6001
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6103
                                                                    v3_txinfo_pair_6001]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_6004
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_txinfo_fields_6004]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_6006
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_80_6006]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_6008
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_82_6008]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_6010
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_84_6010]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_86_6012
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_86_6012]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_88_6014
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_88_6014]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_6016
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_90_6016]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_92_6018
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_92_6018]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_94_6020
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_94_6020]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_96_6022
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_96_6022]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_98_6024
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_98_6024]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_100_6026
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_100_6026]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_102_6028
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_102_6028]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_104_6030
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_104_6030]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_106_6032
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_106_6032]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_108_6034
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_108_6034]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_108_6034]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5991
                                                                    (lam choose_data_case_6043
                                                                    (con integer 0))
                                                                    (lam choose_data_case_6042
                                                                    (con integer 1))
                                                                    (lam choose_data_case_6041
                                                                    (con integer 2))
                                                                    (lam choose_data_case_6040
                                                                    (con integer 3))
                                                                    (lam choose_data_case_6039
                                                                    (con integer 4))
                                                                    (lam choose_data_case_6038
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_6046
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6103
                                                                    v3_si_pair_6046]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_6049
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_si_fields_6049]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_59_6051
                                                                    [(lam CURRENT_SPENDING_UTXO_6052
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_59_6051]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_6054
                                                                    [(lam v3_maybeDatum_6055
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_61_6054]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_6055
                                                                    (lam choose_data_case_6062
                                                                    (con integer 0))
                                                                    (lam choose_data_case_6061
                                                                    (con integer 1))
                                                                    (lam choose_data_case_6060
                                                                    (con integer 2))
                                                                    (lam choose_data_case_6059
                                                                    (con integer 3))
                                                                    (lam choose_data_case_6058
                                                                    (con integer 4))
                                                                    (lam choose_data_case_6057
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_6065
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_6103
                                                                    v3_md_pair_6065]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_6068
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_md_fields_6068]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_43_6070
                                                                    [(lam BLS_DATUM_6071
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [f_nullList_6102
                                                                    v3_shape_tail_43_6070]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    (force
                                                                    [f_ifThenElse_6099
                                                                    [(builtin bls12_381_finalVerify)
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_scalarMul)
                                                                    [(builtin unIData)
                                                                    [f_headList_6100
                                                                    [f_sndPair_6104
                                                                    [(builtin unConstrData)
                                                                    BLS_REDEEMER_5988]]]]
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]]
                                                                    [(builtin bls12_381_G2_scalarMul)
                                                                    [(builtin unIData)
                                                                    [f_headList_6100
                                                                    [f_tailList_6101
                                                                    [f_sndPair_6104
                                                                    [(builtin unConstrData)
                                                                    BLS_REDEEMER_5988]]]]]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    (con bytestring #93e02b6052719f607dacd3a088274f65596bd0d09920b61ab5da61bbdc7f5049334cf11213945d57e5ac7d055d042b7e024aa2b2f08f0a91260805272dc51051c6e47ad4fa403b02b4510b647ae3d1770bac0326a805bbefd48056c8c121bdb8)]]]
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_scalarMul)
                                                                    [(builtin unIData)
                                                                    [f_headList_6100
                                                                    [f_tailList_6101
                                                                    [f_sndPair_6104
                                                                    [(builtin unConstrData)
                                                                    BLS_REDEEMER_5988]]]]]
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #97f1d3a73197d7942695638c4fa9ac0fc3688c4f9774b905a14e3a3f171bac586c55e83ff97a1aeffb3af00adb22c6bb)]]
                                                                    [(builtin bls12_381_G2_scalarMul)
                                                                    [(builtin unIData)
                                                                    [f_headList_6100
                                                                    [f_sndPair_6104
                                                                    [(builtin unConstrData)
                                                                    BLS_REDEEMER_5988]]]]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    (con bytestring #93e02b6052719f607dacd3a088274f65596bd0d09920b61ab5da61bbdc7f5049334cf11213945d57e5ac7d055d042b7e024aa2b2f08f0a91260805272dc51051c6e47ad4fa403b02b4510b647ae3d1770bac0326a805bbefd48056c8c121bdb8)]]]]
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
                                                                    [f_headList_6100
                                                                    v3_md_fields_6068]])
                                                                    [f_tailList_6101
                                                                    v3_md_fields_6068]])]))
                                                                    [f_sndPair_6104
                                                                    v3_md_pair_6065]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_6055]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6100
                                                                    v3_shape_tail_59_6051]])
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_59_6051]])]))
                                                                    [f_headList_6100
                                                                    v3_si_fields_6049]])
                                                                    [f_tailList_6101
                                                                    v3_si_fields_6049]])]))
                                                                    [f_sndPair_6104
                                                                    v3_si_pair_6046]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5991]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_106_6032]])]))
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_104_6030]])]))
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_102_6028]])]))
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_100_6026]])]))
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_98_6024]])]))
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_96_6022]])]))
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_94_6020]])]))
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_92_6018]])]))
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_90_6016]])]))
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_88_6014]])]))
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_86_6012]])]))
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_84_6010]])]))
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_82_6008]])]))
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_80_6006]])]))
                                                                    [f_tailList_6101
                                                                    v3_txinfo_fields_6004]])]))
                                                                    [f_sndPair_6104
                                                                    v3_txinfo_pair_6001]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    BLS_TRANSACTION_5985]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_6100
                                                                    v3_shape_tail_157_5987]])
                                                                    [f_tailList_6101
                                                                    v3_shape_tail_157_5987]])]))
                                                             [f_headList_6100
                                                               v3_shape_tail_155_5984]])
                                                          [f_tailList_6101
                                                            v3_shape_tail_155_5984]])]))
                                                 [f_headList_6100
                                                   v3_ctx_fields_5982]])
                                              [f_tailList_6101
                                                v3_ctx_fields_5982]])]))
                                     [f_sndPair_6104 v3_ctx_pair_5979]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])