(program 1.1.0
[(lam f_ifThenElse_18864
   [(lam f_headList_18865
      [(lam f_tailList_18866
         [(lam f_nullList_18867
            [(lam f_chooseData_18868
               [(lam f_fstPair_18869
                  [(lam f_sndPair_18870
                     (lam ctx_0
                       (force
                         [f_ifThenElse_18864
                           [(builtin equalsInteger)
                             [f_chooseData_18868
                               ctx_0
                               (lam choose_data_case_18636 (con integer 0))
                               (lam choose_data_case_18635 (con integer 1))
                               (lam choose_data_case_18634 (con integer 2))
                               (lam choose_data_case_18633 (con integer 3))
                               (lam choose_data_case_18632 (con integer 4))
                               (lam choose_data_case_18631 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_18639
                                (force
                                  [f_ifThenElse_18864
                                    [(builtin equalsInteger)
                                      [f_fstPair_18869 v3_ctx_pair_18639]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_18642
                                         (force
                                           [f_ifThenElse_18864
                                             [f_nullList_18867
                                               v3_ctx_fields_18642]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_226_18644
                                                  [(lam TIME_TRANSACTION_18645
                                                     (force
                                                       [f_ifThenElse_18864
                                                         [f_nullList_18867
                                                           v3_shape_tail_226_18644]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_228_18647
                                                              [(lam TIME_REDEEMER_18648
                                                                 (force
                                                                   [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_228_18647]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_230_18650
                                                                    [(lam SCRIPT_INFO_18651
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_230_18650]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin equalsInteger)
                                                                    [f_chooseData_18868
                                                                    TIME_TRANSACTION_18645
                                                                    (lam choose_data_case_18658
                                                                    (con integer 0))
                                                                    (lam choose_data_case_18657
                                                                    (con integer 1))
                                                                    (lam choose_data_case_18656
                                                                    (con integer 2))
                                                                    (lam choose_data_case_18655
                                                                    (con integer 3))
                                                                    (lam choose_data_case_18654
                                                                    (con integer 4))
                                                                    (lam choose_data_case_18653
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_18661
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_18869
                                                                    v3_txinfo_pair_18661]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_18664
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_txinfo_fields_18664]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_151_18666
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_151_18666]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_153_18668
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_153_18668]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_155_18670
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_155_18670]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_157_18672
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_157_18672]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_159_18674
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_159_18674]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_161_18676
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_161_18676]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_163_18678
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_163_18678]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_165_18680
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_165_18680]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_167_18682
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_167_18682]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_169_18684
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_169_18684]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_171_18686
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_171_18686]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_173_18688
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_173_18688]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_175_18690
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_175_18690]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_177_18692
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_177_18692]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_179_18694
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_179_18694]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_179_18694]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin equalsInteger)
                                                                    [f_chooseData_18868
                                                                    SCRIPT_INFO_18651
                                                                    (lam choose_data_case_18703
                                                                    (con integer 0))
                                                                    (lam choose_data_case_18702
                                                                    (con integer 1))
                                                                    (lam choose_data_case_18701
                                                                    (con integer 2))
                                                                    (lam choose_data_case_18700
                                                                    (con integer 3))
                                                                    (lam choose_data_case_18699
                                                                    (con integer 4))
                                                                    (lam choose_data_case_18698
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_18706
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_18869
                                                                    v3_si_pair_18706]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_18709
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_si_fields_18709]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_130_18711
                                                                    [(lam CURRENT_SPENDING_UTXO_18712
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_130_18711]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_132_18714
                                                                    [(lam v3_maybeDatum_18715
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_132_18714]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin equalsInteger)
                                                                    [f_chooseData_18868
                                                                    v3_maybeDatum_18715
                                                                    (lam choose_data_case_18722
                                                                    (con integer 0))
                                                                    (lam choose_data_case_18721
                                                                    (con integer 1))
                                                                    (lam choose_data_case_18720
                                                                    (con integer 2))
                                                                    (lam choose_data_case_18719
                                                                    (con integer 3))
                                                                    (lam choose_data_case_18718
                                                                    (con integer 4))
                                                                    (lam choose_data_case_18717
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_18725
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_18869
                                                                    v3_md_pair_18725]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_18728
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_md_fields_18728]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_114_18730
                                                                    [(lam TIME_DATUM_18731
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    v3_shape_tail_114_18730]
                                                                    (delay
                                                                    [(lam link_fields_cached_time_datum_1_18735
                                                                    [(lam time_lb_fields_18748
                                                                    [(lam time_range_start_18753
                                                                    [(lam time_lb_cl_data_18755
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_chooseData_18868
                                                                    time_lb_cl_data_18755
                                                                    (lam choose_data_case_18761
                                                                    (con bool True))
                                                                    (lam choose_data_case_18760
                                                                    (con bool False))
                                                                    (lam choose_data_case_18759
                                                                    (con bool False))
                                                                    (lam choose_data_case_18758
                                                                    (con bool False))
                                                                    (lam choose_data_case_18757
                                                                    (con bool False))
                                                                    (lam choose_data_case_18756
                                                                    (con bool False))]
                                                                    (delay
                                                                    [(lam time_lb_cl_pair_18763
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    [f_sndPair_18870
                                                                    time_lb_cl_pair_18763]]
                                                                    (delay
                                                                    [(lam time_lb_cl_tag_18764
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin equalsInteger)
                                                                    time_lb_cl_tag_18764
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_18865
                                                                    link_fields_cached_time_datum_1_18735]]
                                                                    time_range_start_18753]
                                                                    (delay
                                                                    [(lam EXPIRY_18826
                                                                    [(lam time_ub_fields_18840
                                                                    [(lam time_range_end_18845
                                                                    [(lam time_ub_cl_data_18847
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_chooseData_18868
                                                                    time_ub_cl_data_18847
                                                                    (lam choose_data_case_18853
                                                                    (con bool True))
                                                                    (lam choose_data_case_18852
                                                                    (con bool False))
                                                                    (lam choose_data_case_18851
                                                                    (con bool False))
                                                                    (lam choose_data_case_18850
                                                                    (con bool False))
                                                                    (lam choose_data_case_18849
                                                                    (con bool False))
                                                                    (lam choose_data_case_18848
                                                                    (con bool False))]
                                                                    (delay
                                                                    [(lam time_ub_cl_pair_18855
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    [f_sndPair_18870
                                                                    time_ub_cl_pair_18855]]
                                                                    (delay
                                                                    [(lam time_ub_cl_tag_18856
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin equalsInteger)
                                                                    time_ub_cl_tag_18856
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin lessThanInteger)
                                                                    time_range_end_18845
                                                                    EXPIRY_18826]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin equalsInteger)
                                                                    time_ub_cl_tag_18856
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin subtractInteger)
                                                                    time_range_end_18845
                                                                    (con integer 1)]
                                                                    EXPIRY_18826]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_fstPair_18869
                                                                    time_ub_cl_pair_18855]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    time_ub_cl_data_18847]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_18865
                                                                    [f_tailList_18866
                                                                    time_ub_fields_18840]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_18865
                                                                    [f_sndPair_18870
                                                                    [(builtin unConstrData)
                                                                    [f_headList_18865
                                                                    time_ub_fields_18840]]]]]])
                                                                    [f_sndPair_18870
                                                                    [(builtin unConstrData)
                                                                    [f_headList_18865
                                                                    [f_tailList_18866
                                                                    [f_sndPair_18870
                                                                    [(builtin unConstrData)
                                                                    [f_headList_18865
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    v3_txinfo_fields_18664]]]]]]]]]]]]]]])
                                                                    [(builtin addInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_18865
                                                                    [f_tailList_18866
                                                                    link_fields_cached_time_datum_1_18735]]]
                                                                    (con integer 31536000)]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin equalsInteger)
                                                                    time_lb_cl_tag_18764
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_18865
                                                                    link_fields_cached_time_datum_1_18735]]
                                                                    [(builtin addInteger)
                                                                    time_range_start_18753
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    [(lam EXPIRY_18779
                                                                    [(lam time_ub_fields_18793
                                                                    [(lam time_range_end_18798
                                                                    [(lam time_ub_cl_data_18800
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_chooseData_18868
                                                                    time_ub_cl_data_18800
                                                                    (lam choose_data_case_18806
                                                                    (con bool True))
                                                                    (lam choose_data_case_18805
                                                                    (con bool False))
                                                                    (lam choose_data_case_18804
                                                                    (con bool False))
                                                                    (lam choose_data_case_18803
                                                                    (con bool False))
                                                                    (lam choose_data_case_18802
                                                                    (con bool False))
                                                                    (lam choose_data_case_18801
                                                                    (con bool False))]
                                                                    (delay
                                                                    [(lam time_ub_cl_pair_18808
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [f_nullList_18867
                                                                    [f_sndPair_18870
                                                                    time_ub_cl_pair_18808]]
                                                                    (delay
                                                                    [(lam time_ub_cl_tag_18809
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin equalsInteger)
                                                                    time_ub_cl_tag_18809
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin lessThanInteger)
                                                                    time_range_end_18798
                                                                    EXPIRY_18779]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin equalsInteger)
                                                                    time_ub_cl_tag_18809
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_18864
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin subtractInteger)
                                                                    time_range_end_18798
                                                                    (con integer 1)]
                                                                    EXPIRY_18779]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_fstPair_18869
                                                                    time_ub_cl_pair_18808]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    time_ub_cl_data_18800]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_18865
                                                                    [f_tailList_18866
                                                                    time_ub_fields_18793]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_18865
                                                                    [f_sndPair_18870
                                                                    [(builtin unConstrData)
                                                                    [f_headList_18865
                                                                    time_ub_fields_18793]]]]]])
                                                                    [f_sndPair_18870
                                                                    [(builtin unConstrData)
                                                                    [f_headList_18865
                                                                    [f_tailList_18866
                                                                    [f_sndPair_18870
                                                                    [(builtin unConstrData)
                                                                    [f_headList_18865
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    v3_txinfo_fields_18664]]]]]]]]]]]]]]])
                                                                    [(builtin addInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_18865
                                                                    [f_tailList_18866
                                                                    link_fields_cached_time_datum_1_18735]]]
                                                                    (con integer 31536000)]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_fstPair_18869
                                                                    time_lb_cl_pair_18763]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    time_lb_cl_data_18755]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_18865
                                                                    [f_tailList_18866
                                                                    time_lb_fields_18748]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_18865
                                                                    [f_sndPair_18870
                                                                    [(builtin unConstrData)
                                                                    [f_headList_18865
                                                                    time_lb_fields_18748]]]]]])
                                                                    [f_sndPair_18870
                                                                    [(builtin unConstrData)
                                                                    [f_headList_18865
                                                                    [f_sndPair_18870
                                                                    [(builtin unConstrData)
                                                                    [f_headList_18865
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    [f_tailList_18866
                                                                    v3_txinfo_fields_18664]]]]]]]]]]]]]])
                                                                    [f_sndPair_18870
                                                                    [(builtin unConstrData)
                                                                    TIME_DATUM_18731]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_18865
                                                                    v3_md_fields_18728]])
                                                                    [f_tailList_18866
                                                                    v3_md_fields_18728]])]))
                                                                    [f_sndPair_18870
                                                                    v3_md_pair_18725]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_18715]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_18865
                                                                    v3_shape_tail_130_18711]])
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_130_18711]])]))
                                                                    [f_headList_18865
                                                                    v3_si_fields_18709]])
                                                                    [f_tailList_18866
                                                                    v3_si_fields_18709]])]))
                                                                    [f_sndPair_18870
                                                                    v3_si_pair_18706]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_18651]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_177_18692]])]))
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_175_18690]])]))
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_173_18688]])]))
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_171_18686]])]))
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_169_18684]])]))
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_167_18682]])]))
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_165_18680]])]))
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_163_18678]])]))
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_161_18676]])]))
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_159_18674]])]))
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_157_18672]])]))
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_155_18670]])]))
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_153_18668]])]))
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_151_18666]])]))
                                                                    [f_tailList_18866
                                                                    v3_txinfo_fields_18664]])]))
                                                                    [f_sndPair_18870
                                                                    v3_txinfo_pair_18661]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    TIME_TRANSACTION_18645]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_18865
                                                                    v3_shape_tail_228_18647]])
                                                                    [f_tailList_18866
                                                                    v3_shape_tail_228_18647]])]))
                                                                [f_headList_18865
                                                                  v3_shape_tail_226_18644]])
                                                             [f_tailList_18866
                                                               v3_shape_tail_226_18644]])]))
                                                    [f_headList_18865
                                                      v3_ctx_fields_18642]])
                                                 [f_tailList_18866
                                                   v3_ctx_fields_18642]])]))
                                        [f_sndPair_18870 v3_ctx_pair_18639]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (force (force (builtin sndPair)))])
                 (force (force (builtin fstPair)))])
              (force (builtin chooseData))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])