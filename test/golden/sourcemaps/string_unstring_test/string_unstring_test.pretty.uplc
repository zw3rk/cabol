(program 1.1.0 (lam ctx
  [(lam v3_ctx_pair
    [(lam v3_ctx_tag
      [(lam v3_shape_tag_equal_112
        (force [(force (builtin ifThenElse)) v3_shape_tag_equal_112 (delay [(lam v3_ctx_fields
            [(lam v3_shape_tail_101
              [(lam D_TRANSACTION
                [(lam v3_shape_tail_102
                  [(lam v3_shape_tail_103
                    [(lam SCRIPT_INFO
                      [(lam v3_shape_is_null_104
                        (force [(force (builtin ifThenElse)) v3_shape_is_null_104 (delay [(lam v3_txinfo_pair
                            [(lam v3_txinfo_tag
                              [(lam v3_shape_tag_equal_96
                                (force [(force (builtin ifThenElse)) v3_shape_tag_equal_96 (delay [(lam v3_txinfo_fields
                                    [(lam v3_shape_tail_62
                                      [(lam v3_shape_tail_63
                                        [(lam v3_shape_tail_64
                                          [(lam v3_shape_tail_65
                                            [(lam v3_shape_tail_66
                                              [(lam v3_shape_tail_67
                                                [(lam v3_shape_tail_68
                                                  [(lam v3_shape_tail_69
                                                    [(lam v3_shape_tail_70
                                                      [(lam v3_shape_tail_71
                                                        [(lam v3_shape_tail_72
                                                          [(lam v3_shape_tail_73
                                                            [(lam v3_shape_tail_74
                                                              [(lam v3_shape_tail_75
                                                                [(lam v3_shape_tail_76
                                                                  [(lam v3_shape_tail_77
                                                                    [(lam v3_shape_is_null_78
                                                                      (force [(force (builtin ifThenElse)) v3_shape_is_null_78 (delay [(lam v3_si_pair
                                                                          [(lam v3_si_tag
                                                                            [(lam v3_shape_tag_equal_57
                                                                              (force [(force (builtin ifThenElse)) v3_shape_tag_equal_57 (delay [(lam v3_si_fields
                                                                                  [(lam v3_shape_tail_49
                                                                                    [(lam v3_shape_tail_50
                                                                                      [(lam v3_maybeDatum
                                                                                        [(lam v3_shape_is_null_51
                                                                                          (force [(force (builtin ifThenElse)) v3_shape_is_null_51 (delay [(lam v3_md_pair
                                                                                              [(lam v3_md_tag
                                                                                                [(lam v3_shape_tag_equal_44
                                                                                                  (force [(force (builtin ifThenElse)) v3_shape_tag_equal_44 (delay [(lam v3_md_fields
                                                                                                      [(lam v3_shape_tail_39
                                                                                                        [(lam v3_shape_is_null_40
                                                                                                          (force [(force (builtin ifThenElse)) v3_shape_is_null_40 (delay [(lam WS_JOINED
                                                                                                              [(lam unsrc_len
                                                                                                                [(lam undelim_len
                                                                                                                  [(lam find_delim_7
                                                                                                                    [(lam dp_20
                                                                                                                      [(lam dp_neg_21
                                                                                                                        (force [(force (builtin ifThenElse)) dp_neg_21 (delay (con unit ())) (delay (con unit ()))]))
                                                                                                                        [(builtin lessThanInteger) dp_20 (con integer 0)]])
                                                                                                                      [find_delim_7 (con integer 0)]])
                                                                                                                    [(lam f
                                                                                                                      [(lam x
                                                                                                                        [f (lam v
                                                                                                                            [x x v])])
                                                                                                                        (lam x
                                                                                                                          [f (lam v
                                                                                                                              [x x v])])])
                                                                                                                      (lam self
                                                                                                                        (lam pos_8
                                                                                                                          [(lam end_pos_9
                                                                                                                            [(lam past_end_11
                                                                                                                              (force [(force (builtin ifThenElse)) past_end_11 (delay (con integer -1)) (delay [(lam substr_13
                                                                                                                                  [(lam matches_15
                                                                                                                                    (force [(force (builtin ifThenElse)) matches_15 (delay pos_8) (delay [(lam next_pos_17
                                                                                                                                        [self next_pos_17])
                                                                                                                                        [(builtin addInteger) pos_8 (con integer 1)]])]))
                                                                                                                                    [(builtin equalsByteString) substr_13 (con bytestring #7c)]])
                                                                                                                                  [(builtin sliceByteString) pos_8 undelim_len WS_JOINED]])]))
                                                                                                                              [(builtin lessThanInteger) unsrc_len end_pos_9]])
                                                                                                                            [(builtin addInteger) pos_8 undelim_len]]))]])
                                                                                                                  [(builtin lengthOfByteString) (con bytestring #7c)]])
                                                                                                                [(builtin lengthOfByteString) WS_JOINED]])
                                                                                                              [(builtin appendByteString) [(builtin appendByteString) (con bytestring #616263) (con bytestring #7c)] (con bytestring #78797a)]]) (delay (error))]))
                                                                                                          [(force (builtin nullList)) v3_shape_tail_39]])
                                                                                                        [(force (builtin tailList)) v3_md_fields]])
                                                                                                      [(force (force (builtin sndPair))) v3_md_pair]]) (delay (error))]))
                                                                                                  [(builtin equalsInteger) v3_md_tag (con integer 0)]])
                                                                                                [(force (force (builtin fstPair))) v3_md_pair]])
                                                                                              [(builtin unConstrData) v3_maybeDatum]]) (delay (error))]))
                                                                                          [(force (builtin nullList)) v3_shape_tail_50]])
                                                                                        [(force (builtin headList)) v3_shape_tail_49]])
                                                                                      [(force (builtin tailList)) v3_shape_tail_49]])
                                                                                    [(force (builtin tailList)) v3_si_fields]])
                                                                                  [(force (force (builtin sndPair))) v3_si_pair]]) (delay (error))]))
                                                                              [(builtin equalsInteger) v3_si_tag (con integer 1)]])
                                                                            [(force (force (builtin fstPair))) v3_si_pair]])
                                                                          [(builtin unConstrData) SCRIPT_INFO]]) (delay (error))]))
                                                                      [(force (builtin nullList)) v3_shape_tail_77]])
                                                                    [(force (builtin tailList)) v3_shape_tail_76]])
                                                                  [(force (builtin tailList)) v3_shape_tail_75]])
                                                                [(force (builtin tailList)) v3_shape_tail_74]])
                                                              [(force (builtin tailList)) v3_shape_tail_73]])
                                                            [(force (builtin tailList)) v3_shape_tail_72]])
                                                          [(force (builtin tailList)) v3_shape_tail_71]])
                                                        [(force (builtin tailList)) v3_shape_tail_70]])
                                                      [(force (builtin tailList)) v3_shape_tail_69]])
                                                    [(force (builtin tailList)) v3_shape_tail_68]])
                                                  [(force (builtin tailList)) v3_shape_tail_67]])
                                                [(force (builtin tailList)) v3_shape_tail_66]])
                                              [(force (builtin tailList)) v3_shape_tail_65]])
                                            [(force (builtin tailList)) v3_shape_tail_64]])
                                          [(force (builtin tailList)) v3_shape_tail_63]])
                                        [(force (builtin tailList)) v3_shape_tail_62]])
                                      [(force (builtin tailList)) v3_txinfo_fields]])
                                    [(force (force (builtin sndPair))) v3_txinfo_pair]]) (delay (error))]))
                                [(builtin equalsInteger) v3_txinfo_tag (con integer 0)]])
                              [(force (force (builtin fstPair))) v3_txinfo_pair]])
                            [(builtin unConstrData) D_TRANSACTION]]) (delay (error))]))
                        [(force (builtin nullList)) v3_shape_tail_103]])
                      [(force (builtin headList)) v3_shape_tail_102]])
                    [(force (builtin tailList)) v3_shape_tail_102]])
                  [(force (builtin tailList)) v3_shape_tail_101]])
                [(force (builtin headList)) v3_ctx_fields]])
              [(force (builtin tailList)) v3_ctx_fields]])
            [(force (force (builtin sndPair))) v3_ctx_pair]]) (delay (error))]))
        [(builtin equalsInteger) v3_ctx_tag (con integer 0)]])
      [(force (force (builtin fstPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))