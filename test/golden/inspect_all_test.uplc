(program 1.1.0
[(lam f_ifThenElse_10822
   [(lam f_mkCons_10823
      [(lam f_headList_10824
         [(lam f_tailList_10825
            [(lam f_nullList_10826
               [(lam f_fstPair_10827
                  [(lam f_sndPair_10828
                     [(lam cse_0_10821
                        (lam ctx_0
                          (force
                            [f_ifThenElse_10822
                              [(builtin equalsInteger)
                                [(force (builtin chooseData))
                                  ctx_0
                                  (lam choose_data_case_10662 (con integer 0))
                                  (lam choose_data_case_10661 (con integer 1))
                                  (lam choose_data_case_10660 (con integer 2))
                                  (lam choose_data_case_10659 (con integer 3))
                                  (lam choose_data_case_10658 (con integer 4))
                                  (lam choose_data_case_10657 (con integer 5))]
                                (con integer 0)]
                              (delay
                                [(lam v3_ctx_pair_10665
                                   (force
                                     [f_ifThenElse_10822
                                       [(builtin equalsInteger)
                                         [f_fstPair_10827 v3_ctx_pair_10665]
                                         (con integer 0)]
                                       (delay
                                         [(lam v3_ctx_fields_10668
                                            (force
                                              [f_ifThenElse_10822
                                                [f_nullList_10826
                                                  v3_ctx_fields_10668]
                                                (delay (error))
                                                (delay
                                                  [(lam v3_shape_tail_257_10670
                                                     [(lam D_TRANSACTION_10671
                                                        (force
                                                          [f_ifThenElse_10822
                                                            [f_nullList_10826
                                                              v3_shape_tail_257_10670]
                                                            (delay (error))
                                                            (delay
                                                              [(lam v3_shape_tail_259_10673
                                                                 [(lam D_REDEEMER_10674
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_259_10673]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_261_10676
                                                                    [(lam SCRIPT_INFO_10677
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_261_10676]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_10671
                                                                    (lam choose_data_case_10684
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10683
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10682
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10681
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10680
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10679
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_10687
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_10827
                                                                    v3_txinfo_pair_10687]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_10690
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_txinfo_fields_10690]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_182_10692
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_182_10692]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_184_10694
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_184_10694]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_186_10696
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_186_10696]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_188_10698
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_188_10698]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_190_10700
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_190_10700]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_192_10702
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_192_10702]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_194_10704
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_194_10704]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_196_10706
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_196_10706]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_198_10708
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_198_10708]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_200_10710
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_200_10710]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_202_10712
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_202_10712]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_204_10714
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_204_10714]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_206_10716
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_206_10716]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_208_10718
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_208_10718]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_210_10720
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_210_10720]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_210_10720]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_10677
                                                                    (lam choose_data_case_10729
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10728
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10727
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10726
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10725
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10724
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_10732
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_10827
                                                                    v3_si_pair_10732]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_10735
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_si_fields_10735]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_161_10737
                                                                    [(lam CURRENT_SPENDING_UTXO_10738
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_161_10737]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_163_10740
                                                                    [(lam v3_maybeDatum_10741
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_163_10740]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_10741
                                                                    (lam choose_data_case_10748
                                                                    (con integer 0))
                                                                    (lam choose_data_case_10747
                                                                    (con integer 1))
                                                                    (lam choose_data_case_10746
                                                                    (con integer 2))
                                                                    (lam choose_data_case_10745
                                                                    (con integer 3))
                                                                    (lam choose_data_case_10744
                                                                    (con integer 4))
                                                                    (lam choose_data_case_10743
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_10751
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_10827
                                                                    v3_md_pair_10751]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_10754
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_md_fields_10754]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_145_10756
                                                                    [(lam D_DATUM_10757
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    v3_shape_tail_145_10756]
                                                                    (delay
                                                                    [(lam lu_acc_32_10761
                                                                    [(lam lu_acc_42_10767
                                                                    [(lam lu_head_50_10768
                                                                    [(lam lu_tail_51_10769
                                                                    [(lam lu_acc_58_10776
                                                                    [(lam lu_head_69_10777
                                                                    [(lam lu_tail_70_10778
                                                                    [(lam lu_head_71_10779
                                                                    [(lam lu_tail_72_10780
                                                                    [(lam lu_acc_80_10788
                                                                    [(lam lu_head_94_10789
                                                                    [(lam lu_tail_95_10790
                                                                    [(lam lu_head_96_10791
                                                                    [(lam lu_tail_97_10792
                                                                    [(lam lu_head_98_10793
                                                                    [(lam lu_tail_99_10794
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [(builtin equalsInteger)
                                                                    [(lam f_10813
                                                                    [(lam x_10816
                                                                    [f_10813
                                                                    (lam v_10817
                                                                    [x_10816
                                                                    x_10816
                                                                    v_10817])])
                                                                    (lam x_10814
                                                                    [f_10813
                                                                    (lam v_10815
                                                                    [x_10814
                                                                    x_10814
                                                                    v_10815])])])
                                                                    (lam self_138_10805
                                                                    (lam lst_125_10806
                                                                    (lam acc_126_10807
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [f_nullList_10826
                                                                    lst_125_10806]
                                                                    (delay
                                                                    acc_126_10807)
                                                                    (delay
                                                                    [(lam head_133_10809
                                                                    [(lam tail_135_10811
                                                                    (force
                                                                    [f_ifThenElse_10822
                                                                    [(builtin equalsData)
                                                                    head_133_10809
                                                                    [(builtin iData)
                                                                    (con integer 7)]]
                                                                    (delay
                                                                    [self_138_10805
                                                                    tail_135_10811
                                                                    [(builtin addInteger)
                                                                    acc_126_10807
                                                                    (con integer 1)]])
                                                                    (delay
                                                                    [self_138_10805
                                                                    tail_135_10811
                                                                    acc_126_10807])]))
                                                                    [f_tailList_10825
                                                                    lst_125_10806]])
                                                                    [f_headList_10824
                                                                    lst_125_10806]])]))))
                                                                    [f_mkCons_10823
                                                                    lu_head_94_10789
                                                                    [f_mkCons_10823
                                                                    lu_head_96_10791
                                                                    [f_mkCons_10823
                                                                    lu_head_98_10793
                                                                    [f_mkCons_10823
                                                                    [f_headList_10824
                                                                    lu_tail_99_10794]
                                                                    [cse_0_10821
                                                                    [f_tailList_10825
                                                                    [f_tailList_10825
                                                                    lu_tail_99_10794]]]]]]]
                                                                    (con integer 0)]
                                                                    (con integer 3)]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_tailList_10825
                                                                    lu_tail_97_10792]])
                                                                    [f_headList_10824
                                                                    lu_tail_97_10792]])
                                                                    [f_tailList_10825
                                                                    lu_tail_95_10790]])
                                                                    [f_headList_10824
                                                                    lu_tail_95_10790]])
                                                                    [f_tailList_10825
                                                                    lu_acc_80_10788]])
                                                                    [f_headList_10824
                                                                    lu_acc_80_10788]])
                                                                    [f_mkCons_10823
                                                                    lu_head_69_10777
                                                                    [f_mkCons_10823
                                                                    lu_head_71_10779
                                                                    [f_mkCons_10823
                                                                    [f_headList_10824
                                                                    lu_tail_72_10780]
                                                                    [f_mkCons_10823
                                                                    [(builtin iData)
                                                                    (con integer 5)]
                                                                    [f_tailList_10825
                                                                    [f_tailList_10825
                                                                    lu_tail_72_10780]]]]]]])
                                                                    [f_tailList_10825
                                                                    lu_tail_70_10778]])
                                                                    [f_headList_10824
                                                                    lu_tail_70_10778]])
                                                                    [f_tailList_10825
                                                                    lu_acc_58_10776]])
                                                                    [f_headList_10824
                                                                    lu_acc_58_10776]])
                                                                    [f_mkCons_10823
                                                                    lu_head_50_10768
                                                                    [f_mkCons_10823
                                                                    [f_headList_10824
                                                                    lu_tail_51_10769]
                                                                    [cse_0_10821
                                                                    [f_tailList_10825
                                                                    [f_tailList_10825
                                                                    lu_tail_51_10769]]]]]])
                                                                    [f_tailList_10825
                                                                    lu_acc_42_10767]])
                                                                    [f_headList_10824
                                                                    lu_acc_42_10767]])
                                                                    [f_mkCons_10823
                                                                    [f_headList_10824
                                                                    lu_acc_32_10761]
                                                                    [f_mkCons_10823
                                                                    [(builtin iData)
                                                                    (con integer 11)]
                                                                    [f_tailList_10825
                                                                    [f_tailList_10825
                                                                    lu_acc_32_10761]]]]])
                                                                    [cse_0_10821
                                                                    [f_tailList_10825
                                                                    [(lam wsl_elem_2_30
                                                                    [f_mkCons_10823
                                                                    wsl_elem_2_30
                                                                    [f_mkCons_10823
                                                                    wsl_elem_2_30
                                                                    [f_mkCons_10823
                                                                    wsl_elem_2_30
                                                                    [f_mkCons_10823
                                                                    wsl_elem_2_30
                                                                    [f_mkCons_10823
                                                                    wsl_elem_2_30
                                                                    [(builtin mkNilData)
                                                                    (con unit ())]]]]]])
                                                                    [(builtin iData)
                                                                    (con integer 0)]]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_10824
                                                                    v3_md_fields_10754]])
                                                                    [f_tailList_10825
                                                                    v3_md_fields_10754]])]))
                                                                    [f_sndPair_10828
                                                                    v3_md_pair_10751]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_10741]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_10824
                                                                    v3_shape_tail_161_10737]])
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_161_10737]])]))
                                                                    [f_headList_10824
                                                                    v3_si_fields_10735]])
                                                                    [f_tailList_10825
                                                                    v3_si_fields_10735]])]))
                                                                    [f_sndPair_10828
                                                                    v3_si_pair_10732]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_10677]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_208_10718]])]))
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_206_10716]])]))
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_204_10714]])]))
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_202_10712]])]))
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_200_10710]])]))
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_198_10708]])]))
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_196_10706]])]))
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_194_10704]])]))
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_192_10702]])]))
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_190_10700]])]))
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_188_10698]])]))
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_186_10696]])]))
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_184_10694]])]))
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_182_10692]])]))
                                                                    [f_tailList_10825
                                                                    v3_txinfo_fields_10690]])]))
                                                                    [f_sndPair_10828
                                                                    v3_txinfo_pair_10687]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_10671]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_10824
                                                                    v3_shape_tail_259_10673]])
                                                                    [f_tailList_10825
                                                                    v3_shape_tail_259_10673]])]))
                                                                   [f_headList_10824
                                                                    v3_shape_tail_257_10670]])
                                                                [f_tailList_10825
                                                                  v3_shape_tail_257_10670]])]))
                                                       [f_headList_10824
                                                         v3_ctx_fields_10668]])
                                                    [f_tailList_10825
                                                      v3_ctx_fields_10668]])]))
                                           [f_sndPair_10828 v3_ctx_pair_10665]])
                                       (delay (error))]))
                                  [(builtin unConstrData) ctx_0]])
                              (delay (error))])))
                       [f_mkCons_10823 [(builtin iData) (con integer 7)]]])
                    (force (force (builtin sndPair)))])
                 (force (force (builtin fstPair)))])
              (force (builtin nullList))])
           (force (builtin tailList))])
        (force (builtin headList))])
     (force (builtin mkCons))])
  (force (builtin ifThenElse))])