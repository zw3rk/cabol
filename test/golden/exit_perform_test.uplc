(program 1.1.0
(lam ctx_0
  [(lam v3_ctx_pair_2048
     [(lam v3_ctx_tag_2049
        [(lam v3_shape_tag_equal_92_2050
           (force
             [(force (builtin ifThenElse))
               v3_shape_tag_equal_92_2050
               (delay
                 [(lam v3_ctx_fields_2051
                    [(lam v3_shape_tail_81_2052
                       [(lam D_TRANSACTION_2053
                          [(lam v3_shape_tail_82_2054
                             [(lam v3_shape_tail_83_2056
                                [(lam SCRIPT_INFO_2057
                                   [(lam v3_shape_is_null_84_2058
                                      (force
                                        [(force (builtin ifThenElse))
                                          v3_shape_is_null_84_2058
                                          (delay
                                            [(lam v3_txinfo_pair_2059
                                               [(lam v3_txinfo_tag_2060
                                                  [(lam v3_shape_tag_equal_76_2061
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         v3_shape_tag_equal_76_2061
                                                         (delay
                                                           [(lam v3_txinfo_fields_2062
                                                              [(lam v3_shape_tail_42_2063
                                                                 [(lam v3_shape_tail_43_2064
                                                                    [(lam v3_shape_tail_44_2065
                                                                    [(lam v3_shape_tail_45_2066
                                                                    [(lam v3_shape_tail_46_2067
                                                                    [(lam v3_shape_tail_47_2068
                                                                    [(lam v3_shape_tail_48_2069
                                                                    [(lam v3_shape_tail_49_2070
                                                                    [(lam v3_shape_tail_50_2071
                                                                    [(lam v3_shape_tail_51_2072
                                                                    [(lam v3_shape_tail_52_2073
                                                                    [(lam v3_shape_tail_53_2074
                                                                    [(lam v3_shape_tail_54_2075
                                                                    [(lam v3_shape_tail_55_2076
                                                                    [(lam v3_shape_tail_56_2077
                                                                    [(lam v3_shape_tail_57_2078
                                                                    [(lam v3_shape_is_null_58_2079
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_58_2079
                                                                    (delay
                                                                    [(lam v3_si_pair_2080
                                                                    [(lam v3_si_tag_2081
                                                                    [(lam v3_shape_tag_equal_37_2082
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_37_2082
                                                                    (delay
                                                                    [(lam v3_si_fields_2083
                                                                    [(lam v3_shape_tail_29_2084
                                                                    [(lam v3_shape_tail_30_2086
                                                                    [(lam v3_maybeDatum_2087
                                                                    [(lam v3_shape_is_null_31_2088
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_31_2088
                                                                    (delay
                                                                    [(lam v3_md_pair_2089
                                                                    [(lam v3_md_tag_2090
                                                                    [(lam v3_shape_tag_equal_24_2091
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_24_2091
                                                                    (delay
                                                                    [(lam v3_md_fields_2092
                                                                    [(lam v3_shape_tail_19_2093
                                                                    [(lam v3_shape_is_null_20_2095
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_20_2095
                                                                    (delay
                                                                    [(lam loop_1_2113
                                                                    [loop_1_2113
                                                                    (con integer 1)
                                                                    (con integer 0)])
                                                                    [(lam f_2108
                                                                    [(lam x_2111
                                                                    [f_2108
                                                                    (lam v_2112
                                                                    [x_2111
                                                                    x_2111
                                                                    v_2112])])
                                                                    (lam x_2109
                                                                    [f_2108
                                                                    (lam v_2110
                                                                    [x_2109
                                                                    x_2109
                                                                    v_2110])])])
                                                                    (lam self_2096
                                                                    (lam WS_IDX_2097
                                                                    (lam exit_flag_2_2098
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsInteger)
                                                                    exit_flag_2_2098
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 10)
                                                                    WS_IDX_2097]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin equalsInteger)
                                                                    WS_IDX_2097
                                                                    (con integer 5)]
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 5)
                                                                    WS_IDX_2097]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_IDX_2103
                                                                    [self_2096
                                                                    WS_IDX_2103
                                                                    (con integer 1)])
                                                                    [(builtin addInteger)
                                                                    WS_IDX_2097
                                                                    (con integer 1)]])]))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 5)
                                                                    WS_IDX_2097]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam WS_IDX_2100
                                                                    [self_2096
                                                                    WS_IDX_2100
                                                                    exit_flag_2_2098])
                                                                    [(builtin addInteger)
                                                                    WS_IDX_2097
                                                                    (con integer 1)]])]))]))]))]))))]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_19_2093]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_md_fields_2092]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_md_pair_2089]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_md_tag_2090
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_md_pair_2089]])
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_2087]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_30_2086]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_29_2084]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_29_2084]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_si_fields_2083]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_si_pair_2080]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_si_tag_2081
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_si_pair_2080]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_2057]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_57_2078]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_56_2077]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_55_2076]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_54_2075]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_53_2074]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_52_2073]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_51_2072]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_50_2071]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_49_2070]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_48_2069]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_47_2068]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_46_2067]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_45_2066]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_44_2065]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_43_2064]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_42_2063]])
                                                                [(force
                                                                   (builtin tailList))
                                                                  v3_txinfo_fields_2062]])
                                                             [(force
                                                                (force
                                                                  (builtin sndPair)))
                                                               v3_txinfo_pair_2059]])
                                                         (delay (error))]))
                                                    [(builtin equalsInteger)
                                                      v3_txinfo_tag_2060
                                                      (con integer 0)]])
                                                 [(force
                                                    (force (builtin fstPair)))
                                                   v3_txinfo_pair_2059]])
                                              [(builtin unConstrData)
                                                D_TRANSACTION_2053]])
                                          (delay (error))]))
                                     [(force (builtin nullList))
                                       v3_shape_tail_83_2056]])
                                  [(force (builtin headList))
                                    v3_shape_tail_82_2054]])
                               [(force (builtin tailList))
                                 v3_shape_tail_82_2054]])
                            [(force (builtin tailList)) v3_shape_tail_81_2052]])
                         [(force (builtin headList)) v3_ctx_fields_2051]])
                      [(force (builtin tailList)) v3_ctx_fields_2051]])
                   [(force (force (builtin sndPair))) v3_ctx_pair_2048]])
               (delay (error))]))
          [(builtin equalsInteger) v3_ctx_tag_2049 (con integer 0)]])
       [(force (force (builtin fstPair))) v3_ctx_pair_2048]])
    [(builtin unConstrData) ctx_0]]))