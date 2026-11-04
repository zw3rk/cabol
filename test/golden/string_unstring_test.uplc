(program 1.1.0
[(lam f_chooseData_13962
   [(lam factor_13963
      (lam ctx_0
        (case
          [factor_13963 ctx_0]
          (error)
          (case
            [(builtin unConstrData) ctx_0]
            (lam pv11_pair_a_13940
              (lam pv11_pair_b_13941
                (case
                  [(builtin equalsInteger) pv11_pair_a_13940 (con integer 0)]
                  (error)
                  (case
                    pv11_pair_b_13941
                    (lam pv11_list_h_13960
                      (lam pv11_list_t_13961
                        (case
                          pv11_list_t_13961
                          (lam pv11_list_h_13958
                            (lam pv11_list_t_13959
                              [(lam D_REDEEMER_13747
                                 (case
                                   pv11_list_t_13959
                                   (lam pv11_list_h_13956
                                     (lam pv11_list_t_13957
                                       (case
                                         pv11_list_t_13957
                                         (lam pv11_list_h_13954
                                           (lam pv11_list_t_13955 (error)))
                                         (case
                                           [factor_13963 pv11_list_h_13960]
                                           (error)
                                           (case
                                             [(builtin unConstrData)
                                               pv11_list_h_13960]
                                             (lam pv11_pair_a_13938
                                               (lam pv11_pair_b_13939
                                                 (case
                                                   [(builtin equalsInteger)
                                                     pv11_pair_a_13938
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
                                                           pv11_pair_b_13939]]]
                                                     (error)
                                                     (case
                                                       [factor_13963
                                                         pv11_list_h_13956]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_13956]
                                                         (lam pv11_pair_a_13936
                                                           (lam pv11_pair_b_13937
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_13936
                                                                 (con integer 1)]
                                                               (error)
                                                               (case
                                                                 pv11_pair_b_13937
                                                                 (lam pv11_list_h_13952
                                                                   (lam pv11_list_t_13953
                                                                    (case
                                                                    pv11_list_t_13953
                                                                    (lam pv11_list_h_13950
                                                                    (lam pv11_list_t_13951
                                                                    (case
                                                                    pv11_list_t_13951
                                                                    (lam pv11_list_h_13948
                                                                    (lam pv11_list_t_13949
                                                                    (error)))
                                                                    (case
                                                                    [factor_13963
                                                                    pv11_list_h_13952]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_13952]
                                                                    (lam pv11_pair_a_13934
                                                                    (lam pv11_pair_b_13935
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_13934
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_211_13812
                                                                    [(lam v3_pay_txid_197_13813
                                                                    [(lam v3_shape_tail_212_13814
                                                                    [(lam v3_pay_idx_198_13815
                                                                    (case
                                                                    v3_shape_tail_212_13814
                                                                    (lam pv11_list_h_13946
                                                                    (lam pv11_list_t_13947
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_13962
                                                                    v3_pay_txid_197_13813
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_13962
                                                                    v3_pay_idx_198_13815
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_13963
                                                                    pv11_list_h_13950]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_13950]
                                                                    (lam pv11_pair_a_13932
                                                                    (lam pv11_pair_b_13933
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_13932
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_13933
                                                                    (lam pv11_list_h_13944
                                                                    (lam pv11_list_t_13945
                                                                    [(lam D_DATUM_13847
                                                                    (case
                                                                    pv11_list_t_13945
                                                                    (lam pv11_list_h_13942
                                                                    (lam pv11_list_t_13943
                                                                    (error)))
                                                                    [(lam str_sum_59_13854
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 21)
                                                                    [(builtin addInteger)
                                                                    (con integer 1)
                                                                    str_sum_59_13854]]
                                                                    [(lam str_oldlen_8_13855
                                                                    [(lam str_have_24_13861
                                                                    [(lam str_spaces_27_13863
                                                                    [(lam str_tailstart_35_13867
                                                                    [(lam str_tailraw_37_13868
                                                                    [(lam str_cat_50_13874
                                                                    [(lam unstr_srclen_66_13875
                                                                    [(lam unstr_dellen_67_13876
                                                                    [(lam unstr_find_68_13891
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    unstr_srclen_66_13875
                                                                    (con integer 1)]
                                                                    [(lam unstr_ended_80_13895
                                                                    [(lam unstr_m_83_13897
                                                                    [(lam unstr_ismatch_86_13899
                                                                    [(lam unstr_newscan_117_13913
                                                                    [(lam unstr_newexamined_118_13914
                                                                    [(lam unstr_m_123_13916
                                                                    [(lam unstr_act1_139_13924
                                                                    (con unit ()))
                                                                    [(builtin addInteger)
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ended_80_13895
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    (con integer 1))])
                                                                    (con integer 1)]])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    unstr_newscan_117_13913
                                                                    unstr_srclen_66_13875]
                                                                    (con integer -1)
                                                                    [unstr_find_68_13891
                                                                    unstr_newscan_117_13913
                                                                    unstr_srclen_66_13875
                                                                    unstr_dellen_67_13876])])
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ended_80_13895
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ismatch_86_13899
                                                                    (delay
                                                                    [(builtin addInteger)
                                                                    unstr_m_83_13897
                                                                    unstr_dellen_67_13876])
                                                                    (delay
                                                                    unstr_srclen_66_13875)]))])])
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ended_80_13895
                                                                    (delay
                                                                    (con integer 0))
                                                                    (delay
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    unstr_ismatch_86_13899
                                                                    (delay
                                                                    [(builtin addInteger)
                                                                    unstr_m_83_13897
                                                                    unstr_dellen_67_13876])
                                                                    (delay
                                                                    unstr_srclen_66_13875)]))])])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    unstr_m_83_13897
                                                                    (con integer 0)]
                                                                    (con bool True)
                                                                    (con bool False))])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    unstr_srclen_66_13875]
                                                                    (con integer -1)
                                                                    [unstr_find_68_13891
                                                                    (con integer 0)
                                                                    unstr_srclen_66_13875
                                                                    unstr_dellen_67_13876])])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    (con integer 0)
                                                                    unstr_srclen_66_13875]
                                                                    (con bool True)
                                                                    (con bool False))]
                                                                    (error)))
                                                                    [(lam f_13886
                                                                    [(lam x_13889
                                                                    [f_13886
                                                                    (lam v_13890
                                                                    [x_13889
                                                                    x_13889
                                                                    v_13890])])
                                                                    (lam x_13887
                                                                    [f_13886
                                                                    (lam v_13888
                                                                    [x_13887
                                                                    x_13887
                                                                    v_13888])])])
                                                                    (lam find_self_165_13877
                                                                    (lam find_pos_166_13878
                                                                    (lam find_srclen_167_13879
                                                                    (lam find_dellen_168_13880
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    find_srclen_167_13879
                                                                    [(builtin addInteger)
                                                                    find_pos_166_13878
                                                                    find_dellen_168_13880]]
                                                                    (case
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sliceByteString)
                                                                    find_pos_166_13878
                                                                    find_dellen_168_13880
                                                                    str_cat_50_13874]
                                                                    (con bytestring #7c)]
                                                                    [find_self_165_13877
                                                                    [(builtin addInteger)
                                                                    find_pos_166_13878
                                                                    (con integer 1)]
                                                                    find_srclen_167_13879
                                                                    find_dellen_168_13880]
                                                                    find_pos_166_13878)
                                                                    (con integer -1))))))]])
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #7c)]])
                                                                    [(builtin lengthOfByteString)
                                                                    str_cat_50_13874]])
                                                                    [(builtin appendByteString)
                                                                    [(builtin appendByteString)
                                                                    [(builtin sliceByteString)
                                                                    (con integer 0)
                                                                    str_have_24_13861
                                                                    (con bytestring #)]
                                                                    str_spaces_27_13863]
                                                                    [(builtin appendByteString)
                                                                    (con bytestring #616263)
                                                                    [(builtin appendByteString)
                                                                    (con bytestring #7c)
                                                                    [(builtin appendByteString)
                                                                    (con bytestring #78797a)
                                                                    [(builtin sliceByteString)
                                                                    str_tailstart_35_13867
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    str_tailraw_37_13868
                                                                    (con integer 0)]
                                                                    str_tailraw_37_13868
                                                                    (con integer 0))
                                                                    (con bytestring #)]]]]]])
                                                                    [(builtin subtractInteger)
                                                                    str_oldlen_8_13855
                                                                    str_tailstart_35_13867]])
                                                                    [(builtin subtractInteger)
                                                                    [(builtin addInteger)
                                                                    (con integer 1)
                                                                    str_sum_59_13854]
                                                                    (con integer 1)]])
                                                                    [(builtin replicateByte)
                                                                    [(builtin subtractInteger)
                                                                    (con integer 0)
                                                                    str_have_24_13861]
                                                                    (con integer 32)]])
                                                                    (case
                                                                    [(builtin lessThanInteger)
                                                                    str_oldlen_8_13855
                                                                    (con integer 0)]
                                                                    (con integer 0)
                                                                    str_oldlen_8_13855)])
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #)]]
                                                                    (error)))
                                                                    [(builtin addInteger)
                                                                    [(builtin addInteger)
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #616263)]
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #7c)]]
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #78797a)]]]))
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_13933]]))
                                                                    (error)))))))))))
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_211_13812]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_211_13812]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    pv11_pair_b_13935]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    pv11_pair_b_13935]]))))))))
                                                                    (error))))
                                                                 (error))))))))))))))))
                                   (error)))
                                [(force (builtin headList)) pv11_list_t_13961]]))
                          (error))))
                    (error)))))))))
     (lam ctx_13964
       [f_chooseData_13962
         ctx_13964
         (con bool True)
         (con bool False)
         (con bool False)
         (con bool False)
         (con bool False)])])
  (force (builtin chooseData))])