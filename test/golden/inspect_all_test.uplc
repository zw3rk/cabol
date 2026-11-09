(program 1.1.0
[(lam f_mkCons_11707
   [(lam f_headList_11708
      [(lam f_tailList_11709
         [(lam f_chooseData_11710
            [(lam factor_11711
               [(lam cse_0_11706
                  (lam ctx_0
                    (case
                      [factor_11711 ctx_0]
                      (error)
                      (case
                        [(builtin unConstrData) ctx_0]
                        (lam pv11_pair_a_11684
                          (lam pv11_pair_b_11685
                            (case
                              [(builtin equalsInteger)
                                pv11_pair_a_11684
                                (con integer 0)]
                              (error)
                              (case
                                pv11_pair_b_11685
                                (lam pv11_list_h_11704
                                  (lam pv11_list_t_11705
                                    (case
                                      pv11_list_t_11705
                                      (lam pv11_list_h_11702
                                        (lam pv11_list_t_11703
                                          [(lam D_REDEEMER_11512
                                             (case
                                               pv11_list_t_11703
                                               (lam pv11_list_h_11700
                                                 (lam pv11_list_t_11701
                                                   (case
                                                     pv11_list_t_11701
                                                     (lam pv11_list_h_11698
                                                       (lam pv11_list_t_11699
                                                         (error)))
                                                     (case
                                                       [factor_11711
                                                         pv11_list_h_11704]
                                                       (error)
                                                       (case
                                                         [(builtin unConstrData)
                                                           pv11_list_h_11704]
                                                         (lam pv11_pair_a_11682
                                                           (lam pv11_pair_b_11683
                                                             (case
                                                               [(builtin equalsInteger)
                                                                 pv11_pair_a_11682
                                                                 (con integer 0)]
                                                               (error)
                                                               (case
                                                                 [(force
                                                                    (builtin nullList))
                                                                   [f_tailList_11709
                                                                    [(force
                                                                    (builtin dropList))
                                                                    (con integer 15)
                                                                    pv11_pair_b_11683]]]
                                                                 (error)
                                                                 (case
                                                                   [factor_11711
                                                                    pv11_list_h_11700]
                                                                   (error)
                                                                   (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_11700]
                                                                    (lam pv11_pair_a_11680
                                                                    (lam pv11_pair_b_11681
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_11680
                                                                    (con integer 1)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_11681
                                                                    (lam pv11_list_h_11696
                                                                    (lam pv11_list_t_11697
                                                                    (case
                                                                    pv11_list_t_11697
                                                                    (lam pv11_list_h_11694
                                                                    (lam pv11_list_t_11695
                                                                    (case
                                                                    pv11_list_t_11695
                                                                    (lam pv11_list_h_11692
                                                                    (lam pv11_list_t_11693
                                                                    (error)))
                                                                    (case
                                                                    [factor_11711
                                                                    pv11_list_h_11696]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_11696]
                                                                    (lam pv11_pair_a_11678
                                                                    (lam pv11_pair_b_11679
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_11678
                                                                    (con integer 0)]
                                                                    (error)
                                                                    [(lam v3_shape_tail_174_11577
                                                                    [(lam v3_pay_txid_160_11578
                                                                    [(lam v3_shape_tail_175_11579
                                                                    [(lam v3_pay_idx_161_11580
                                                                    (case
                                                                    v3_shape_tail_175_11579
                                                                    (lam pv11_list_h_11690
                                                                    (lam pv11_list_t_11691
                                                                    (error)))
                                                                    (case
                                                                    [f_chooseData_11710
                                                                    v3_pay_txid_160_11578
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)]
                                                                    (error)
                                                                    (case
                                                                    [f_chooseData_11710
                                                                    v3_pay_idx_161_11580
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool False)
                                                                    (con bool True)
                                                                    (con bool False)]
                                                                    (error)
                                                                    (case
                                                                    [factor_11711
                                                                    pv11_list_h_11694]
                                                                    (error)
                                                                    (case
                                                                    [(builtin unConstrData)
                                                                    pv11_list_h_11694]
                                                                    (lam pv11_pair_a_11676
                                                                    (lam pv11_pair_b_11677
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    pv11_pair_a_11676
                                                                    (con integer 0)]
                                                                    (error)
                                                                    (case
                                                                    pv11_pair_b_11677
                                                                    (lam pv11_list_h_11688
                                                                    (lam pv11_list_t_11689
                                                                    [(lam D_DATUM_11612
                                                                    (case
                                                                    pv11_list_t_11689
                                                                    (lam pv11_list_h_11686
                                                                    (lam pv11_list_t_11687
                                                                    (error)))
                                                                    [(lam lu_acc_32_11616
                                                                    [(lam lu_acc_42_11622
                                                                    [(lam lu_head_50_11623
                                                                    [(lam lu_tail_51_11624
                                                                    [(lam lu_acc_58_11631
                                                                    [(lam lu_head_69_11632
                                                                    [(lam lu_tail_70_11633
                                                                    [(lam lu_head_71_11634
                                                                    [(lam lu_tail_72_11635
                                                                    [(lam lu_acc_80_11643
                                                                    [(lam lu_head_94_11644
                                                                    [(lam lu_tail_95_11645
                                                                    [(lam lu_head_96_11646
                                                                    [(lam lu_tail_97_11647
                                                                    [(lam lu_head_98_11648
                                                                    [(lam lu_tail_99_11649
                                                                    (case
                                                                    [(builtin equalsInteger)
                                                                    [(lam f_11668
                                                                    [(lam x_11671
                                                                    [f_11668
                                                                    (lam v_11672
                                                                    [x_11671
                                                                    x_11671
                                                                    v_11672])])
                                                                    (lam x_11669
                                                                    [f_11668
                                                                    (lam v_11670
                                                                    [x_11669
                                                                    x_11669
                                                                    v_11670])])])
                                                                    (lam self_138_11660
                                                                    (lam lst_125_11661
                                                                    (lam acc_126_11662
                                                                    (case
                                                                    [(force
                                                                    (builtin nullList))
                                                                    lst_125_11661]
                                                                    [(lam head_133_11664
                                                                    [(lam tail_135_11666
                                                                    (case
                                                                    [(builtin equalsData)
                                                                    head_133_11664
                                                                    [(builtin iData)
                                                                    (con integer 7)]]
                                                                    [self_138_11660
                                                                    tail_135_11666
                                                                    acc_126_11662]
                                                                    [self_138_11660
                                                                    tail_135_11666
                                                                    [(builtin addInteger)
                                                                    acc_126_11662
                                                                    (con integer 1)]]))
                                                                    [f_tailList_11709
                                                                    lst_125_11661]])
                                                                    [f_headList_11708
                                                                    lst_125_11661]]
                                                                    acc_126_11662))))
                                                                    [f_mkCons_11707
                                                                    lu_head_94_11644
                                                                    [f_mkCons_11707
                                                                    lu_head_96_11646
                                                                    [f_mkCons_11707
                                                                    lu_head_98_11648
                                                                    [f_mkCons_11707
                                                                    [f_headList_11708
                                                                    lu_tail_99_11649]
                                                                    [cse_0_11706
                                                                    [f_tailList_11709
                                                                    [f_tailList_11709
                                                                    lu_tail_99_11649]]]]]]]
                                                                    (con integer 0)]
                                                                    (con integer 3)]
                                                                    (error)
                                                                    (con unit ())))
                                                                    [f_tailList_11709
                                                                    lu_tail_97_11647]])
                                                                    [f_headList_11708
                                                                    lu_tail_97_11647]])
                                                                    [f_tailList_11709
                                                                    lu_tail_95_11645]])
                                                                    [f_headList_11708
                                                                    lu_tail_95_11645]])
                                                                    [f_tailList_11709
                                                                    lu_acc_80_11643]])
                                                                    [f_headList_11708
                                                                    lu_acc_80_11643]])
                                                                    [f_mkCons_11707
                                                                    lu_head_69_11632
                                                                    [f_mkCons_11707
                                                                    lu_head_71_11634
                                                                    [f_mkCons_11707
                                                                    [f_headList_11708
                                                                    lu_tail_72_11635]
                                                                    [f_mkCons_11707
                                                                    [(builtin iData)
                                                                    (con integer 5)]
                                                                    [f_tailList_11709
                                                                    [f_tailList_11709
                                                                    lu_tail_72_11635]]]]]]])
                                                                    [f_tailList_11709
                                                                    lu_tail_70_11633]])
                                                                    [f_headList_11708
                                                                    lu_tail_70_11633]])
                                                                    [f_tailList_11709
                                                                    lu_acc_58_11631]])
                                                                    [f_headList_11708
                                                                    lu_acc_58_11631]])
                                                                    [f_mkCons_11707
                                                                    lu_head_50_11623
                                                                    [f_mkCons_11707
                                                                    [f_headList_11708
                                                                    lu_tail_51_11624]
                                                                    [cse_0_11706
                                                                    [f_tailList_11709
                                                                    [f_tailList_11709
                                                                    lu_tail_51_11624]]]]]])
                                                                    [f_tailList_11709
                                                                    lu_acc_42_11622]])
                                                                    [f_headList_11708
                                                                    lu_acc_42_11622]])
                                                                    [f_mkCons_11707
                                                                    [f_headList_11708
                                                                    lu_acc_32_11616]
                                                                    [f_mkCons_11707
                                                                    [(builtin iData)
                                                                    (con integer 11)]
                                                                    [f_tailList_11709
                                                                    [f_tailList_11709
                                                                    lu_acc_32_11616]]]]])
                                                                    [cse_0_11706
                                                                    [f_tailList_11709
                                                                    [(lam wsl_elem_2_30
                                                                    [f_mkCons_11707
                                                                    wsl_elem_2_30
                                                                    [f_mkCons_11707
                                                                    wsl_elem_2_30
                                                                    [f_mkCons_11707
                                                                    wsl_elem_2_30
                                                                    [f_mkCons_11707
                                                                    wsl_elem_2_30
                                                                    [f_mkCons_11707
                                                                    wsl_elem_2_30
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]])
                                                                    [(builtin iData)
                                                                    (con integer 0)]]]]]))
                                                                    [f_headList_11708
                                                                    pv11_pair_b_11677]]))
                                                                    (error)))))))))))
                                                                    [f_headList_11708
                                                                    v3_shape_tail_174_11577]])
                                                                    [f_tailList_11709
                                                                    v3_shape_tail_174_11577]])
                                                                    [f_headList_11708
                                                                    pv11_pair_b_11679]])
                                                                    [f_tailList_11709
                                                                    pv11_pair_b_11679]]))))))))
                                                                    (error))))
                                                                    (error))))))))))))))))
                                               (error)))
                                            [f_headList_11708
                                              pv11_list_t_11705]]))
                                      (error))))
                                (error)))))))))
                 [f_mkCons_11707 [(builtin iData) (con integer 7)]]])
              (lam ctx_11712
                [f_chooseData_11710
                  ctx_11712
                  (con bool True)
                  (con bool False)
                  (con bool False)
                  (con bool False)
                  (con bool False)])])
           (force (builtin chooseData))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin mkCons))])