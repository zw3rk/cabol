(program 1.1.0
[(lam f_ifThenElse_7206
   [(lam f_headList_7207
      [(lam f_tailList_7208
         [(lam f_nullList_7209
            [(lam f_fstPair_7210
               [(lam f_sndPair_7211
                  (lam ctx_0
                    (force
                      [f_ifThenElse_7206
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_7069 (con integer 0))
                            (lam choose_data_case_7068 (con integer 1))
                            (lam choose_data_case_7067 (con integer 2))
                            (lam choose_data_case_7066 (con integer 3))
                            (lam choose_data_case_7065 (con integer 4))
                            (lam choose_data_case_7064 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_7072
                             (force
                               [f_ifThenElse_7206
                                 [(builtin equalsInteger)
                                   [f_fstPair_7210 v3_ctx_pair_7072]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_7075
                                      (force
                                        [f_ifThenElse_7206
                                          [f_nullList_7209 v3_ctx_fields_7075]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_176_7077
                                               [(lam GROTH_TRANSACTION_7078
                                                  (force
                                                    [f_ifThenElse_7206
                                                      [f_nullList_7209
                                                        v3_shape_tail_176_7077]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_178_7080
                                                           [(lam GROTH_REDEEMER_7081
                                                              (force
                                                                [f_ifThenElse_7206
                                                                  [f_nullList_7209
                                                                    v3_shape_tail_178_7080]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_180_7083
                                                                    [(lam SCRIPT_INFO_7084
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_180_7083]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    GROTH_TRANSACTION_7078
                                                                    (lam choose_data_case_7091
                                                                    (con integer 0))
                                                                    (lam choose_data_case_7090
                                                                    (con integer 1))
                                                                    (lam choose_data_case_7089
                                                                    (con integer 2))
                                                                    (lam choose_data_case_7088
                                                                    (con integer 3))
                                                                    (lam choose_data_case_7087
                                                                    (con integer 4))
                                                                    (lam choose_data_case_7086
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_7094
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_7210
                                                                    v3_txinfo_pair_7094]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_7097
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_txinfo_fields_7097]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_101_7099
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_101_7099]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_103_7101
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_103_7101]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_105_7103
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_105_7103]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_107_7105
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_107_7105]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_109_7107
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_109_7107]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_111_7109
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_111_7109]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_113_7111
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_113_7111]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_115_7113
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_115_7113]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_117_7115
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_117_7115]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_119_7117
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_119_7117]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_121_7119
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_121_7119]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_123_7121
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_123_7121]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_125_7123
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_125_7123]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_127_7125
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_127_7125]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_129_7127
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_129_7127]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_129_7127]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_7084
                                                                    (lam choose_data_case_7136
                                                                    (con integer 0))
                                                                    (lam choose_data_case_7135
                                                                    (con integer 1))
                                                                    (lam choose_data_case_7134
                                                                    (con integer 2))
                                                                    (lam choose_data_case_7133
                                                                    (con integer 3))
                                                                    (lam choose_data_case_7132
                                                                    (con integer 4))
                                                                    (lam choose_data_case_7131
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_7139
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_7210
                                                                    v3_si_pair_7139]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_7142
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_si_fields_7142]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_7144
                                                                    [(lam CURRENT_SPENDING_UTXO_7145
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_80_7144]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_7147
                                                                    [(lam v3_maybeDatum_7148
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_82_7147]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_7148
                                                                    (lam choose_data_case_7155
                                                                    (con integer 0))
                                                                    (lam choose_data_case_7154
                                                                    (con integer 1))
                                                                    (lam choose_data_case_7153
                                                                    (con integer 2))
                                                                    (lam choose_data_case_7152
                                                                    (con integer 3))
                                                                    (lam choose_data_case_7151
                                                                    (con integer 4))
                                                                    (lam choose_data_case_7150
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_7158
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_7210
                                                                    v3_md_pair_7158]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_7161
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_md_fields_7161]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_64_7163
                                                                    [(lam GROTH_DATUM_7164
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [f_nullList_7209
                                                                    v3_shape_tail_64_7163]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    (force
                                                                    [f_ifThenElse_7206
                                                                    [(builtin bls12_381_finalVerify)
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    [(builtin unBData)
                                                                    [f_headList_7207
                                                                    [f_tailList_7208
                                                                    [f_sndPair_7211
                                                                    [(builtin unConstrData)
                                                                    GROTH_REDEEMER_7081]]]]]]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    [(builtin unBData)
                                                                    [f_headList_7207
                                                                    [f_tailList_7208
                                                                    [f_tailList_7208
                                                                    [f_sndPair_7211
                                                                    [(builtin unConstrData)
                                                                    GROTH_REDEEMER_7081]]]]]]]]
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
                                                                    [f_headList_7207
                                                                    [f_sndPair_7211
                                                                    [(builtin unConstrData)
                                                                    GROTH_REDEEMER_7081]]]]
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    (con bytestring #ac9b60d5afcbd5663a8a44b7c5a02f19e9a77ab0a35bd65809bb5c67ec582c897feb04decc694b13e08587f3ff9b5b60)]]]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    (con bytestring #89380275bbc8e5dcea7dc4dd7e0550ff2ac480905396eda55062650f8d251c96eb480673937cc6d9d6a44aaa56ca66dc122915c824a0857e2ee414a3dccb23ae691ae54329781315a0c75df1c04d6d7a50a030fc866f09d516020ef82324afae)]]
                                                                    [(builtin bls12_381_millerLoop)
                                                                    [(builtin bls12_381_G1_uncompress)
                                                                    [(builtin unBData)
                                                                    [f_headList_7207
                                                                    [f_tailList_7208
                                                                    [f_tailList_7208
                                                                    [f_tailList_7208
                                                                    [f_sndPair_7211
                                                                    [(builtin unConstrData)
                                                                    GROTH_REDEEMER_7081]]]]]]]]
                                                                    [(builtin bls12_381_G2_uncompress)
                                                                    (con bytestring #8d0273f6bf31ed37c3b8d68083ec3d8e20b5f2cc170fa24b9b5be35b34ed013f9a921f1cad1644d4bdb14674247234c8049cd1dbb2d2c3581e54c088135fef36505a6823d61b859437bfc79b617030dc8b40e32bad1fa85b9c0f368af6d38d3c)]]]]]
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
                                                                    [f_headList_7207
                                                                    v3_md_fields_7161]])
                                                                    [f_tailList_7208
                                                                    v3_md_fields_7161]])]))
                                                                    [f_sndPair_7211
                                                                    v3_md_pair_7158]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_7148]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_7207
                                                                    v3_shape_tail_80_7144]])
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_80_7144]])]))
                                                                    [f_headList_7207
                                                                    v3_si_fields_7142]])
                                                                    [f_tailList_7208
                                                                    v3_si_fields_7142]])]))
                                                                    [f_sndPair_7211
                                                                    v3_si_pair_7139]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_7084]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_127_7125]])]))
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_125_7123]])]))
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_123_7121]])]))
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_121_7119]])]))
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_119_7117]])]))
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_117_7115]])]))
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_115_7113]])]))
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_113_7111]])]))
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_111_7109]])]))
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_109_7107]])]))
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_107_7105]])]))
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_105_7103]])]))
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_103_7101]])]))
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_101_7099]])]))
                                                                    [f_tailList_7208
                                                                    v3_txinfo_fields_7097]])]))
                                                                    [f_sndPair_7211
                                                                    v3_txinfo_pair_7094]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    GROTH_TRANSACTION_7078]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_7207
                                                                    v3_shape_tail_178_7080]])
                                                                    [f_tailList_7208
                                                                    v3_shape_tail_178_7080]])]))
                                                             [f_headList_7207
                                                               v3_shape_tail_176_7077]])
                                                          [f_tailList_7208
                                                            v3_shape_tail_176_7077]])]))
                                                 [f_headList_7207
                                                   v3_ctx_fields_7075]])
                                              [f_tailList_7208
                                                v3_ctx_fields_7075]])]))
                                     [f_sndPair_7211 v3_ctx_pair_7072]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])