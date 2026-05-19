(program 1.0.0
(lam ctx
  [(lam v3_ctx_pair
     [(lam v3_ctx_fields
        [(lam D_CONTEXT
           [(lam POOL_SCRIPT
              [(lam pair_38
                 [(lam txfields_32
                    [(lam tl_33
                       [(lam tl_34
                          [(lam ash_outs_d_2
                             [(lam ash_outs_l_3
                                [(lam ash_out_4
                                   [(lam pair_27
                                      [(lam ash_out_fields_5
                                         [(lam ash_addr_6
                                            [(lam ash_addr_pair_7
                                               [(lam ash_addr_fields_8
                                                  [(lam ash_pc_9
                                                     [(lam ash_pc_pair_10
                                                        [(lam ash_pc_tag_11
                                                           [(lam ash_is_script_14
                                                              (force
                                                                [(force
                                                                   (builtin ifThenElse))
                                                                  ash_is_script_14
                                                                  (delay
                                                                    [(lam ash_pc_fields_12
                                                                    [(lam ash_hash_13
                                                                    [(lam ash_hash_eq_15
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    ash_hash_eq_15
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsData)
                                                                    ash_hash_13
                                                                    POOL_SCRIPT]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    ash_pc_fields_12]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    ash_pc_pair_10]])
                                                                  (delay
                                                                    (error))]))
                                                             [(builtin equalsInteger)
                                                               ash_pc_tag_11
                                                               (con integer 1)]])
                                                          [(force
                                                             (force
                                                               (builtin fstPair)))
                                                            ash_pc_pair_10]])
                                                       [(builtin unConstrData)
                                                         ash_pc_9]])
                                                    [(force (builtin headList))
                                                      ash_addr_fields_8]])
                                                 [(force
                                                    (force (builtin sndPair)))
                                                   ash_addr_pair_7]])
                                              [(builtin unConstrData)
                                                ash_addr_6]])
                                           [(force (builtin headList))
                                             ash_out_fields_5]])
                                        [(force (force (builtin sndPair)))
                                          pair_27]])
                                     [(builtin unConstrData) ash_out_4]])
                                  [(force (builtin headList)) ash_outs_l_3]])
                               [(builtin unListData) ash_outs_d_2]])
                            [(force (builtin headList)) tl_34]])
                         [(force (builtin tailList)) tl_33]])
                      [(force (builtin tailList)) txfields_32]])
                   [(force (force (builtin sndPair))) pair_38]])
                [(builtin unConstrData) D_CONTEXT]])
             [(builtin bData)
               (con bytestring #abababababababababababababababababababababababababababab)]])
          [(force (builtin headList)) v3_ctx_fields]])
       [(force (force (builtin sndPair))) v3_ctx_pair]])
    [(builtin unConstrData) ctx]]))