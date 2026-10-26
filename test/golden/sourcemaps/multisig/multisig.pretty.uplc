(program 1.1.0 [(lam f_headList_9092
  [(lam Z_9028
    (lam ctx_0
      (case [(force (builtin chooseData)) ctx_0 (con bool True) (con bool False) (con bool False) (con bool False) (con bool False)] (error) (case [(builtin unConstrData) ctx_0] (lam pv11_pair_a_9040
        (lam pv11_pair_b_9041
          (case [(builtin equalsInteger) pv11_pair_a_9040 (con integer 0)] (error) (case pv11_pair_b_9041 (lam pv11_list_h_9090
            (lam pv11_list_t_9091
              (case pv11_list_t_9091 (lam pv11_list_h_9088
                (lam pv11_list_t_9089
                  [(lam MULTISIG_REDEEMER_8885
                    (case pv11_list_t_9089 (lam pv11_list_h_9086
                      (lam pv11_list_t_9087
                        (case pv11_list_t_9087 (lam pv11_list_h_9084
                          (lam pv11_list_t_9085
                            (error))) (case [(force (builtin chooseData)) pv11_list_h_9090 (con bool True) (con bool False) (con bool False) (con bool False) (con bool False)] (error) (case [(builtin unConstrData) pv11_list_h_9090] (lam pv11_pair_a_9038
                          (lam pv11_pair_b_9039
                            (case [(builtin equalsInteger) pv11_pair_a_9038 (con integer 0)] (error) (case pv11_pair_b_9039 (lam pv11_list_h_9082
                              (lam pv11_list_t_9083
                                (case pv11_list_t_9083 (lam pv11_list_h_9080
                                  (lam pv11_list_t_9081
                                    (case pv11_list_t_9081 (lam pv11_list_h_9078
                                      (lam pv11_list_t_9079
                                        (case pv11_list_t_9079 (lam pv11_list_h_9076
                                          (lam pv11_list_t_9077
                                            (case pv11_list_t_9077 (lam pv11_list_h_9074
                                              (lam pv11_list_t_9075
                                                (case pv11_list_t_9075 (lam pv11_list_h_9072
                                                  (lam pv11_list_t_9073
                                                    (case pv11_list_t_9073 (lam pv11_list_h_9070
                                                      (lam pv11_list_t_9071
                                                        (case pv11_list_t_9071 (lam pv11_list_h_9068
                                                          (lam pv11_list_t_9069
                                                            (case pv11_list_t_9069 (lam pv11_list_h_9066
                                                              (lam pv11_list_t_9067
                                                                (case pv11_list_t_9067 (lam pv11_list_h_9064
                                                                  (lam pv11_list_t_9065
                                                                    (case pv11_list_t_9065 (lam pv11_list_h_9062
                                                                      (lam pv11_list_t_9063
                                                                        (case pv11_list_t_9063 (lam pv11_list_h_9060
                                                                          (lam pv11_list_t_9061
                                                                            (case pv11_list_t_9061 (lam pv11_list_h_9058
                                                                              (lam pv11_list_t_9059
                                                                                (case pv11_list_t_9059 (lam pv11_list_h_9056
                                                                                  (lam pv11_list_t_9057
                                                                                    (case pv11_list_t_9057 (lam pv11_list_h_9054
                                                                                      (lam pv11_list_t_9055
                                                                                        (case pv11_list_t_9055 (lam pv11_list_h_9052
                                                                                          (lam pv11_list_t_9053
                                                                                            (case [(force (builtin nullList)) pv11_list_t_9053] (error) (case [(force (builtin chooseData)) pv11_list_h_9086 (con bool True) (con bool False) (con bool False) (con bool False) (con bool False)] (error) (case [(builtin unConstrData) pv11_list_h_9086] (lam pv11_pair_a_9036
                                                                                              (lam pv11_pair_b_9037
                                                                                                (case [(builtin equalsInteger) pv11_pair_a_9036 (con integer 1)] (error) (case pv11_pair_b_9037 (lam pv11_list_h_9050
                                                                                                  (lam pv11_list_t_9051
                                                                                                    [(lam CURRENT_SPENDING_UTXO_8949
                                                                                                      (case pv11_list_t_9051 (lam pv11_list_h_9048
                                                                                                        (lam pv11_list_t_9049
                                                                                                          (case pv11_list_t_9049 (lam pv11_list_h_9046
                                                                                                            (lam pv11_list_t_9047
                                                                                                              (error))) (case [(force (builtin chooseData)) pv11_list_h_9048 (con bool True) (con bool False) (con bool False) (con bool False) (con bool False)] (error) (case [(builtin unConstrData) pv11_list_h_9048] (lam pv11_pair_a_9034
                                                                                                            (lam pv11_pair_b_9035
                                                                                                              (case [(builtin equalsInteger) pv11_pair_a_9034 (con integer 0)] (error) (case pv11_pair_b_9035 (lam pv11_list_h_9044
                                                                                                                (lam pv11_list_t_9045
                                                                                                                  (case pv11_list_t_9045 (lam pv11_list_h_9042
                                                                                                                    (lam pv11_list_t_9043
                                                                                                                      (error))) [Z_9028 (lam self_6_8970
                                                                                                                      (lam WS_SIGNER_INDEX_8971
                                                                                                                        (lam WS_SIGNATURE_COUNT_8972
                                                                                                                          (case [(builtin lessThanInteger) (con integer 3) WS_SIGNER_INDEX_8971] (force [(force (builtin ifThenElse)) [Z_9028 (lam self_36_8988
                                                                                                                                (lam lst_38_8989
                                                                                                                                  (lam item_39_8990
                                                                                                                                    (case [(force (builtin nullList)) lst_38_8989] (case [(builtin equalsData) [f_headList_9092 lst_38_8989] item_39_8990] [self_36_8988 [(force (builtin tailList)) lst_38_8989] item_39_8990] (con bool True)) (con bool False))))) [(builtin unListData) [f_headList_9092 [(force (builtin tailList)) [(force (builtin dropList)) (con integer 7) pv11_pair_b_9039]]]] [Z_9028 (lam self_13_9003
                                                                                                                                  (lam fnd_lst_14_9004
                                                                                                                                    (lam fnd_idx_15_9005
                                                                                                                                      (case [(builtin equalsInteger) fnd_idx_15_9005 (con integer 0)] [self_13_9003 [(force (builtin tailList)) fnd_lst_14_9004] [(builtin subtractInteger) fnd_idx_15_9005 (con integer 1)]] [f_headList_9092 [(force (force (builtin sndPair))) [(builtin unConstrData) [f_headList_9092 fnd_lst_14_9004]]]])))) [(builtin unListData) [f_headList_9092 [(force (force (builtin sndPair))) [(builtin unConstrData) pv11_list_h_9044]]]] [(builtin subtractInteger) WS_SIGNER_INDEX_8971 (con integer 1)]]] (delay [self_6_8970 [(builtin addInteger) WS_SIGNER_INDEX_8971 (con integer 1)] [(builtin addInteger) WS_SIGNATURE_COUNT_8972 (con integer 1)]]) (delay [self_6_8970 [(builtin addInteger) WS_SIGNER_INDEX_8971 (con integer 1)] WS_SIGNATURE_COUNT_8972])]) (case [(builtin lessThanInteger) WS_SIGNATURE_COUNT_8972 (con integer 2)] (con unit ()) (error)))))) (con integer 1) (con integer 0)]))) (error)))))))))) (error)))
                                                                                                      [f_headList_9092 pv11_pair_b_9037]])) (error)))))))))) (error)))) (error)))) (error)))) (error)))) (error)))) (error)))) (error)))) (error)))) (error)))) (error)))) (error)))) (error)))) (error)))) (error)))) (error)))) (error)))))))))) (error)))
                    [f_headList_9092 pv11_list_t_9091]])) (error)))) (error)))))))))
    (lam f_9029
      [(lam x_9030
        [f_9029 (lam v_9031
            [x_9030 x_9030 v_9031])])
        (lam x_9032
          [f_9029 (lam v_9033
              [x_9032 x_9032 v_9033])])])])
  (force (builtin headList))])