(program 1.0.0
(lam ctx
  [(lam NUMS
     [(lam upd_newd_14
        [(lam upd_at_11
           [(lam upd_zi_30
              [(lam NUMS
                 (force
                   [(force (builtin ifThenElse))
                     [(lam x_34
                        [(lam x_34_int_37
                           [(lam eq_result_38
                              (force
                                [(force (builtin ifThenElse))
                                  eq_result_38
                                  (delay (con bool False))
                                  (delay (con bool True))]))
                             [(builtin equalsInteger)
                               x_34_int_37
                               (con integer 99)]])
                          [(builtin unIData) x_34]])
                       [(lam idx_find_40
                          [(lam fnd_zi_52 [idx_find_40 NUMS fnd_zi_52])
                            [(builtin subtractInteger)
                              (con integer 2)
                              (con integer 1)]])
                         [(lam f
                            [(lam x [f (lam v [x x v])])
                              (lam x [f (lam v [x x v])])])
                           (lam self
                             (lam fnd_lst_41
                               (lam fnd_idx_42
                                 [(lam fnd_iz_43
                                    (force
                                      [(force (builtin ifThenElse))
                                        fnd_iz_43
                                        (delay
                                          [(lam fnd_h_47 fnd_h_47)
                                            [(force (builtin headList))
                                              fnd_lst_41]])
                                        (delay
                                          [(lam fnd_t_44
                                             [(lam fnd_dec_45
                                                [self fnd_t_44 fnd_dec_45])
                                               [(builtin subtractInteger)
                                                 fnd_idx_42
                                                 (con integer 1)]])
                                            [(force (builtin tailList))
                                              fnd_lst_41]])]))
                                   [(builtin equalsInteger)
                                     fnd_idx_42
                                     (con integer 0)]])))]]]
                     (delay (error))
                     (delay (con unit ()))]))
                [upd_at_11 NUMS upd_zi_30]])
             [(builtin subtractInteger) (con integer 2) (con integer 1)]])
          [(lam f [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])
            (lam self
              (lam upd_lst_12
                (lam upd_idx_13
                  [(lam upd_iz_15
                     (force
                       [(force (builtin ifThenElse))
                         upd_iz_15
                         (delay
                           [(lam upd_t_17
                              [(lam upd_r0_18 upd_r0_18)
                                [(force (builtin mkCons)) upd_newd_14 upd_t_17]])
                             [(force (builtin tailList)) upd_lst_12]])
                         (delay
                           [(lam upd_h_16
                              [(lam upd_t_17
                                 [(lam upd_dec_21
                                    [(lam upd_rec_23
                                       [(lam upd_re_24 upd_re_24)
                                         [(force (builtin mkCons))
                                           upd_h_16
                                           upd_rec_23]])
                                      [self upd_t_17 upd_dec_21]])
                                   [(builtin subtractInteger)
                                     upd_idx_13
                                     (con integer 1)]])
                                [(force (builtin tailList)) upd_lst_12]])
                             [(force (builtin headList)) upd_lst_12]])]))
                    [(builtin equalsInteger) upd_idx_13 (con integer 0)]])))]])
       [(builtin iData) (con integer 99)]])
    [(lam wsl_nil_1
       [(lam wsl_elem_2
          [(lam wsl_cons_3
             [(lam wsl_cons_4 [(force (builtin mkCons)) wsl_elem_2 wsl_cons_4])
               [(force (builtin mkCons)) wsl_elem_2 wsl_cons_3]])
            [(force (builtin mkCons)) wsl_elem_2 wsl_nil_1]])
         [(builtin iData) (con integer 0)]])
      [(builtin mkNilData) (con unit ())]]]))