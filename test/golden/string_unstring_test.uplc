(program 1.1.0
(lam ctx_0
  [(lam v3_ctx_pair_2563
     [(lam v3_ctx_tag_2564
        [(lam v3_shape_tag_equal_112_2565
           (force
             [(force (builtin ifThenElse))
               v3_shape_tag_equal_112_2565
               (delay
                 [(lam v3_ctx_fields_2566
                    [(lam v3_shape_tail_101_2567
                       [(lam D_TRANSACTION_2568
                          [(lam v3_shape_tail_102_2569
                             [(lam v3_shape_tail_103_2571
                                [(lam SCRIPT_INFO_2572
                                   [(lam v3_shape_is_null_104_2573
                                      (force
                                        [(force (builtin ifThenElse))
                                          v3_shape_is_null_104_2573
                                          (delay
                                            [(lam v3_txinfo_pair_2574
                                               [(lam v3_txinfo_tag_2575
                                                  [(lam v3_shape_tag_equal_96_2576
                                                     (force
                                                       [(force
                                                          (builtin ifThenElse))
                                                         v3_shape_tag_equal_96_2576
                                                         (delay
                                                           [(lam v3_txinfo_fields_2577
                                                              [(lam v3_shape_tail_62_2578
                                                                 [(lam v3_shape_tail_63_2579
                                                                    [(lam v3_shape_tail_64_2580
                                                                    [(lam v3_shape_tail_65_2581
                                                                    [(lam v3_shape_tail_66_2582
                                                                    [(lam v3_shape_tail_67_2583
                                                                    [(lam v3_shape_tail_68_2584
                                                                    [(lam v3_shape_tail_69_2585
                                                                    [(lam v3_shape_tail_70_2586
                                                                    [(lam v3_shape_tail_71_2587
                                                                    [(lam v3_shape_tail_72_2588
                                                                    [(lam v3_shape_tail_73_2589
                                                                    [(lam v3_shape_tail_74_2590
                                                                    [(lam v3_shape_tail_75_2591
                                                                    [(lam v3_shape_tail_76_2592
                                                                    [(lam v3_shape_tail_77_2593
                                                                    [(lam v3_shape_is_null_78_2594
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_78_2594
                                                                    (delay
                                                                    [(lam v3_si_pair_2595
                                                                    [(lam v3_si_tag_2596
                                                                    [(lam v3_shape_tag_equal_57_2597
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_57_2597
                                                                    (delay
                                                                    [(lam v3_si_fields_2598
                                                                    [(lam v3_shape_tail_49_2599
                                                                    [(lam v3_shape_tail_50_2601
                                                                    [(lam v3_maybeDatum_2602
                                                                    [(lam v3_shape_is_null_51_2603
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_51_2603
                                                                    (delay
                                                                    [(lam v3_md_pair_2604
                                                                    [(lam v3_md_tag_2605
                                                                    [(lam v3_shape_tag_equal_44_2606
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_tag_equal_44_2606
                                                                    (delay
                                                                    [(lam v3_md_fields_2607
                                                                    [(lam v3_shape_tail_39_2608
                                                                    [(lam v3_shape_is_null_40_2610
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    v3_shape_is_null_40_2610
                                                                    (delay
                                                                    [(lam WS_JOINED_2613
                                                                    [(lam unsrc_len_2614
                                                                    [(lam undelim_len_2615
                                                                    [(lam find_delim_7_2628
                                                                    [(lam dp_20_2629
                                                                    [(lam dp_neg_21_2630
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    dp_neg_21_2630
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    [(builtin lessThanInteger)
                                                                    dp_20_2629
                                                                    (con integer 0)]])
                                                                    [find_delim_7_2628
                                                                    (con integer 0)]])
                                                                    [(lam f_2623
                                                                    [(lam x_2626
                                                                    [f_2623
                                                                    (lam v_2627
                                                                    [x_2626
                                                                    x_2626
                                                                    v_2627])])
                                                                    (lam x_2624
                                                                    [f_2623
                                                                    (lam v_2625
                                                                    [x_2624
                                                                    x_2624
                                                                    v_2625])])])
                                                                    (lam self_2616
                                                                    (lam pos_8_2617
                                                                    [(lam end_pos_9_2618
                                                                    [(lam past_end_11_2619
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    past_end_11_2619
                                                                    (delay
                                                                    (con integer -1))
                                                                    (delay
                                                                    [(lam substr_13_2620
                                                                    [(lam matches_15_2621
                                                                    (force
                                                                    [(force
                                                                    (builtin ifThenElse))
                                                                    matches_15_2621
                                                                    (delay
                                                                    pos_8_2617)
                                                                    (delay
                                                                    [(lam next_pos_17_2622
                                                                    [self_2616
                                                                    next_pos_17_2622])
                                                                    [(builtin addInteger)
                                                                    pos_8_2617
                                                                    (con integer 1)]])]))
                                                                    [(builtin equalsByteString)
                                                                    substr_13_2620
                                                                    (con bytestring #7c)]])
                                                                    [(builtin sliceByteString)
                                                                    pos_8_2617
                                                                    undelim_len_2615
                                                                    WS_JOINED_2613]])]))
                                                                    [(builtin lessThanInteger)
                                                                    unsrc_len_2614
                                                                    end_pos_9_2618]])
                                                                    [(builtin addInteger)
                                                                    pos_8_2617
                                                                    undelim_len_2615]]))]])
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #7c)]])
                                                                    [(builtin lengthOfByteString)
                                                                    WS_JOINED_2613]])
                                                                    [(builtin appendByteString)
                                                                    [(builtin appendByteString)
                                                                    (con bytestring #616263)
                                                                    (con bytestring #7c)]
                                                                    (con bytestring #78797a)]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_39_2608]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_md_fields_2607]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_md_pair_2604]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_md_tag_2605
                                                                    (con integer 0)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_md_pair_2604]])
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_2602]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_50_2601]])
                                                                    [(force
                                                                    (builtin headList))
                                                                    v3_shape_tail_49_2599]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_49_2599]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_si_fields_2598]])
                                                                    [(force
                                                                    (force
                                                                    (builtin sndPair)))
                                                                    v3_si_pair_2595]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin equalsInteger)
                                                                    v3_si_tag_2596
                                                                    (con integer 1)]])
                                                                    [(force
                                                                    (force
                                                                    (builtin fstPair)))
                                                                    v3_si_pair_2595]])
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_2572]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(force
                                                                    (builtin nullList))
                                                                    v3_shape_tail_77_2593]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_76_2592]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_75_2591]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_74_2590]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_73_2589]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_72_2588]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_71_2587]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_70_2586]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_69_2585]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_68_2584]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_67_2583]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_66_2582]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_65_2581]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_64_2580]])
                                                                    [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_63_2579]])
                                                                   [(force
                                                                    (builtin tailList))
                                                                    v3_shape_tail_62_2578]])
                                                                [(force
                                                                   (builtin tailList))
                                                                  v3_txinfo_fields_2577]])
                                                             [(force
                                                                (force
                                                                  (builtin sndPair)))
                                                               v3_txinfo_pair_2574]])
                                                         (delay (error))]))
                                                    [(builtin equalsInteger)
                                                      v3_txinfo_tag_2575
                                                      (con integer 0)]])
                                                 [(force
                                                    (force (builtin fstPair)))
                                                   v3_txinfo_pair_2574]])
                                              [(builtin unConstrData)
                                                D_TRANSACTION_2568]])
                                          (delay (error))]))
                                     [(force (builtin nullList))
                                       v3_shape_tail_103_2571]])
                                  [(force (builtin headList))
                                    v3_shape_tail_102_2569]])
                               [(force (builtin tailList))
                                 v3_shape_tail_102_2569]])
                            [(force (builtin tailList)) v3_shape_tail_101_2567]])
                         [(force (builtin headList)) v3_ctx_fields_2566]])
                      [(force (builtin tailList)) v3_ctx_fields_2566]])
                   [(force (force (builtin sndPair))) v3_ctx_pair_2563]])
               (delay (error))]))
          [(builtin equalsInteger) v3_ctx_tag_2564 (con integer 0)]])
       [(force (force (builtin fstPair))) v3_ctx_pair_2563]])
    [(builtin unConstrData) ctx_0]]))