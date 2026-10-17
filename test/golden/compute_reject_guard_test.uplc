(program 1.1.0
[(lam f_ifThenElse_5058
   [(lam f_headList_5059
      [(lam f_tailList_5060
         [(lam f_nullList_5061
            [(lam f_fstPair_5062
               [(lam f_sndPair_5063
                  (lam ctx_0
                    (force
                      [f_ifThenElse_5058
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4948 (con integer 0))
                            (lam choose_data_case_4947 (con integer 1))
                            (lam choose_data_case_4946 (con integer 2))
                            (lam choose_data_case_4945 (con integer 3))
                            (lam choose_data_case_4944 (con integer 4))
                            (lam choose_data_case_4943 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4951
                             (force
                               [f_ifThenElse_5058
                                 [(builtin equalsInteger)
                                   [f_fstPair_5062 v3_ctx_pair_4951]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4954
                                      (force
                                        [f_ifThenElse_5058
                                          [f_nullList_5061 v3_ctx_fields_4954]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_137_4956
                                               [(lam SPEND_TRANSACTION_4957
                                                  (force
                                                    [f_ifThenElse_5058
                                                      [f_nullList_5061
                                                        v3_shape_tail_137_4956]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_139_4959
                                                           [(lam SPEND_REDEEMER_4960
                                                              (force
                                                                [f_ifThenElse_5058
                                                                  [f_nullList_5061
                                                                    v3_shape_tail_139_4959]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_141_4962
                                                                    [(lam SCRIPT_INFO_4963
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_141_4962]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SPEND_TRANSACTION_4957
                                                                    (lam choose_data_case_4970
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4969
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4968
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4967
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4966
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4965
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4973
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5062
                                                                    v3_txinfo_pair_4973]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4976
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_txinfo_fields_4976]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_62_4978
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_62_4978]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_64_4980
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_64_4980]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_66_4982
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_66_4982]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_68_4984
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_68_4984]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_70_4986
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_70_4986]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_72_4988
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_72_4988]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_74_4990
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_74_4990]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_76_4992
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_76_4992]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_78_4994
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_78_4994]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_4996
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_80_4996]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_4998
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_82_4998]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_5000
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_84_5000]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_86_5002
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_86_5002]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_88_5004
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_88_5004]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_5006
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_90_5006]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_90_5006]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4963
                                                                    (lam choose_data_case_5015
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5014
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5013
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5012
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5011
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5010
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5018
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5062
                                                                    v3_si_pair_5018]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_5021
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_si_fields_5021]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_41_5023
                                                                    [(lam CURRENT_SPENDING_UTXO_5024
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_41_5023]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_43_5026
                                                                    [(lam v3_maybeDatum_5027
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_43_5026]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_5027
                                                                    (lam choose_data_case_5034
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5033
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5032
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5031
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5030
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5029
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_5037
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5062
                                                                    v3_md_pair_5037]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_5040
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_md_fields_5040]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_25_5042
                                                                    [(lam SPEND_DATUM_5043
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [f_nullList_5061
                                                                    v3_shape_tail_25_5042]
                                                                    (delay
                                                                    [(lam link_fields_cached_spend_datum_1_5047
                                                                    (force
                                                                    [f_ifThenElse_5058
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_5059
                                                                    [f_tailList_5060
                                                                    link_fields_cached_spend_datum_1_5047]]]
                                                                    [(builtin addInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_5059
                                                                    link_fields_cached_spend_datum_1_5047]]
                                                                    (con integer 5)]]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [f_sndPair_5063
                                                                    [(builtin unConstrData)
                                                                    SPEND_DATUM_5043]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5059
                                                                    v3_md_fields_5040]])
                                                                    [f_tailList_5060
                                                                    v3_md_fields_5040]])]))
                                                                    [f_sndPair_5063
                                                                    v3_md_pair_5037]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_5027]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5059
                                                                    v3_shape_tail_41_5023]])
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_41_5023]])]))
                                                                    [f_headList_5059
                                                                    v3_si_fields_5021]])
                                                                    [f_tailList_5060
                                                                    v3_si_fields_5021]])]))
                                                                    [f_sndPair_5063
                                                                    v3_si_pair_5018]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4963]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_88_5004]])]))
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_86_5002]])]))
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_84_5000]])]))
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_82_4998]])]))
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_80_4996]])]))
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_78_4994]])]))
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_76_4992]])]))
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_74_4990]])]))
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_72_4988]])]))
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_70_4986]])]))
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_68_4984]])]))
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_66_4982]])]))
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_64_4980]])]))
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_62_4978]])]))
                                                                    [f_tailList_5060
                                                                    v3_txinfo_fields_4976]])]))
                                                                    [f_sndPair_5063
                                                                    v3_txinfo_pair_4973]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SPEND_TRANSACTION_4957]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5059
                                                                    v3_shape_tail_139_4959]])
                                                                    [f_tailList_5060
                                                                    v3_shape_tail_139_4959]])]))
                                                             [f_headList_5059
                                                               v3_shape_tail_137_4956]])
                                                          [f_tailList_5060
                                                            v3_shape_tail_137_4956]])]))
                                                 [f_headList_5059
                                                   v3_ctx_fields_4954]])
                                              [f_tailList_5060
                                                v3_ctx_fields_4954]])]))
                                     [f_sndPair_5063 v3_ctx_pair_4951]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])