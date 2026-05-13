(program 1.0.0
(lam ctx
  [(lam NUMS
     [(lam upd_newd_24
        [(lam upd_at_21
           [(lam upd_zi_40
              [(lam NUMS
                 (force
                   [(force (builtin ifThenElse))
                     [(lam x_44
                        [(lam x_44_int_47
                           [(lam eq_result_48
                              (force
                                [(force (builtin ifThenElse))
                                  eq_result_48
                                  (delay (con bool False))
                                  (delay (con bool True))]))
                             [(builtin equalsInteger)
                               x_44_int_47
                               (con integer 99)]])
                          [(builtin unIData) x_44]])
                       [(lam idx_find_50
                          [(lam fnd_zi_62 [idx_find_50 NUMS fnd_zi_62])
                            [(builtin subtractInteger)
                              (con integer 2)
                              (con integer 1)]])
                         [(lam f
                            [(lam x [f (lam v [x x v])])
                              (lam x [f (lam v [x x v])])])
                           (lam self
                             (lam fnd_lst_51
                               (lam fnd_idx_52
                                 [(lam fnd_iz_53
                                    (force
                                      [(force (builtin ifThenElse))
                                        fnd_iz_53
                                        (delay
                                          [(lam fnd_h_57 fnd_h_57)
                                            [(force (builtin headList))
                                              fnd_lst_51]])
                                        (delay
                                          [(lam fnd_t_54
                                             [(lam fnd_dec_55
                                                [self fnd_t_54 fnd_dec_55])
                                               [(builtin subtractInteger)
                                                 fnd_idx_52
                                                 (con integer 1)]])
                                            [(force (builtin tailList))
                                              fnd_lst_51]])]))
                                   [(builtin equalsInteger)
                                     fnd_idx_52
                                     (con integer 0)]])))]]]
                     (delay (error))
                     (delay (con unit ()))]))
                [upd_at_21 NUMS upd_zi_40]])
             [(builtin subtractInteger) (con integer 2) (con integer 1)]])
          [(lam f [(lam x [f (lam v [x x v])]) (lam x [f (lam v [x x v])])])
            (lam self
              (lam upd_lst_22
                (lam upd_idx_23
                  [(lam upd_iz_25
                     (force
                       [(force (builtin ifThenElse))
                         upd_iz_25
                         (delay
                           [(lam upd_t_27
                              [(lam upd_r0_28 upd_r0_28)
                                [(force (builtin mkCons)) upd_newd_24 upd_t_27]])
                             [(force (builtin tailList)) upd_lst_22]])
                         (delay
                           [(lam upd_h_26
                              [(lam upd_t_27
                                 [(lam upd_dec_31
                                    [(lam upd_rec_33
                                       [(lam upd_re_34 upd_re_34)
                                         [(force (builtin mkCons))
                                           upd_h_26
                                           upd_rec_33]])
                                      [self upd_t_27 upd_dec_31]])
                                   [(builtin subtractInteger)
                                     upd_idx_23
                                     (con integer 1)]])
                                [(force (builtin tailList)) upd_lst_22]])
                             [(force (builtin headList)) upd_lst_22]])]))
                    [(builtin equalsInteger) upd_idx_23 (con integer 0)]])))]])
       [(builtin iData) (con integer 99)]])
    [(lam wsl_nil_1
       [(lam wsl_elem_2
          [(lam wsl_cons_3
             [(lam wsl_cons_4 [(force (builtin mkCons)) wsl_elem_2 wsl_cons_4])
               [(force (builtin mkCons)) wsl_elem_2 wsl_cons_3]])
            [(force (builtin mkCons)) wsl_elem_2 wsl_nil_1]])
         [(builtin iData) (con integer 0)]])
      [(builtin mkNilData) (con unit ())]]]))