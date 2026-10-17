(program 1.1.0
[(lam f_ifThenElse_4018
   [(lam f_headList_4019
      [(lam f_tailList_4020
         [(lam f_nullList_4021
            [(lam f_fstPair_4022
               [(lam f_sndPair_4023
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4018
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_3921 (con integer 0))
                            (lam choose_data_case_3920 (con integer 1))
                            (lam choose_data_case_3919 (con integer 2))
                            (lam choose_data_case_3918 (con integer 3))
                            (lam choose_data_case_3917 (con integer 4))
                            (lam choose_data_case_3916 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_3924
                             (force
                               [f_ifThenElse_4018
                                 [(builtin equalsInteger)
                                   [f_fstPair_4022 v3_ctx_pair_3924]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_3927
                                      (force
                                        [f_ifThenElse_4018
                                          [f_nullList_4021 v3_ctx_fields_3927]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_114_3929
                                               [(lam CONTRACT_TRANSACTION_3930
                                                  (force
                                                    [f_ifThenElse_4018
                                                      [f_nullList_4021
                                                        v3_shape_tail_114_3929]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_116_3932
                                                           [(lam CONTRACT_REDEEMER_3933
                                                              (force
                                                                [f_ifThenElse_4018
                                                                  [f_nullList_4021
                                                                    v3_shape_tail_116_3932]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_118_3935
                                                                    [(lam SCRIPT_INFO_3936
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_118_3935]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    CONTRACT_TRANSACTION_3930
                                                                    (lam choose_data_case_3943
                                                                    (con integer 0))
                                                                    (lam choose_data_case_3942
                                                                    (con integer 1))
                                                                    (lam choose_data_case_3941
                                                                    (con integer 2))
                                                                    (lam choose_data_case_3940
                                                                    (con integer 3))
                                                                    (lam choose_data_case_3939
                                                                    (con integer 4))
                                                                    (lam choose_data_case_3938
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_3946
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4022
                                                                    v3_txinfo_pair_3946]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_3949
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_txinfo_fields_3949]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_39_3951
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_39_3951]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_41_3953
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_41_3953]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_43_3955
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_43_3955]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_45_3957
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_45_3957]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_47_3959
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_47_3959]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_49_3961
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_49_3961]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_51_3963
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_51_3963]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_53_3965
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_53_3965]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_55_3967
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_55_3967]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_57_3969
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_57_3969]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_59_3971
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_59_3971]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_3973
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_61_3973]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_63_3975
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_63_3975]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_65_3977
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_65_3977]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_67_3979
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_67_3979]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_67_3979]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_3936
                                                                    (lam choose_data_case_3988
                                                                    (con integer 0))
                                                                    (lam choose_data_case_3987
                                                                    (con integer 1))
                                                                    (lam choose_data_case_3986
                                                                    (con integer 2))
                                                                    (lam choose_data_case_3985
                                                                    (con integer 3))
                                                                    (lam choose_data_case_3984
                                                                    (con integer 4))
                                                                    (lam choose_data_case_3983
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_3991
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4022
                                                                    v3_si_pair_3991]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_3994
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_si_fields_3994]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_18_3996
                                                                    [(lam CURRENT_SPENDING_UTXO_3997
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_18_3996]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_20_3999
                                                                    [(lam v3_maybeDatum_4000
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_20_3999]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4000
                                                                    (lam choose_data_case_4007
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4006
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4005
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4004
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4003
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4002
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4010
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4022
                                                                    v3_md_pair_4010]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4013
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_md_fields_4013]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_2_4015
                                                                    [(lam CONTRACT_DATUM_4016
                                                                    (force
                                                                    [f_ifThenElse_4018
                                                                    [f_nullList_4021
                                                                    v3_shape_tail_2_4015]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4019
                                                                    v3_md_fields_4013]])
                                                                    [f_tailList_4020
                                                                    v3_md_fields_4013]])]))
                                                                    [f_sndPair_4023
                                                                    v3_md_pair_4010]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4000]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4019
                                                                    v3_shape_tail_18_3996]])
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_18_3996]])]))
                                                                    [f_headList_4019
                                                                    v3_si_fields_3994]])
                                                                    [f_tailList_4020
                                                                    v3_si_fields_3994]])]))
                                                                    [f_sndPair_4023
                                                                    v3_si_pair_3991]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_3936]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_65_3977]])]))
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_63_3975]])]))
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_61_3973]])]))
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_59_3971]])]))
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_57_3969]])]))
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_55_3967]])]))
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_53_3965]])]))
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_51_3963]])]))
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_49_3961]])]))
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_47_3959]])]))
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_45_3957]])]))
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_43_3955]])]))
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_41_3953]])]))
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_39_3951]])]))
                                                                    [f_tailList_4020
                                                                    v3_txinfo_fields_3949]])]))
                                                                    [f_sndPair_4023
                                                                    v3_txinfo_pair_3946]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    CONTRACT_TRANSACTION_3930]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4019
                                                                    v3_shape_tail_116_3932]])
                                                                    [f_tailList_4020
                                                                    v3_shape_tail_116_3932]])]))
                                                             [f_headList_4019
                                                               v3_shape_tail_114_3929]])
                                                          [f_tailList_4020
                                                            v3_shape_tail_114_3929]])]))
                                                 [f_headList_4019
                                                   v3_ctx_fields_3927]])
                                              [f_tailList_4020
                                                v3_ctx_fields_3927]])]))
                                     [f_sndPair_4023 v3_ctx_pair_3924]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])