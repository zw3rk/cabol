(program 1.1.0
[(lam f_ifThenElse_5645
   [(lam f_headList_5646
      [(lam f_tailList_5647
         [(lam f_nullList_5648
            [(lam f_fstPair_5649
               [(lam f_sndPair_5650
                  (lam ctx_0
                    (force
                      [f_ifThenElse_5645
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_5530 (con integer 0))
                            (lam choose_data_case_5529 (con integer 1))
                            (lam choose_data_case_5528 (con integer 2))
                            (lam choose_data_case_5527 (con integer 3))
                            (lam choose_data_case_5526 (con integer 4))
                            (lam choose_data_case_5525 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_5533
                             (force
                               [f_ifThenElse_5645
                                 [(builtin equalsInteger)
                                   [f_fstPair_5649 v3_ctx_pair_5533]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_5536
                                      (force
                                        [f_ifThenElse_5645
                                          [f_nullList_5648 v3_ctx_fields_5536]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_155_5538
                                               [(lam D_TRANSACTION_5539
                                                  (force
                                                    [f_ifThenElse_5645
                                                      [f_nullList_5648
                                                        v3_shape_tail_155_5538]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_157_5541
                                                           [(lam D_REDEEMER_5542
                                                              (force
                                                                [f_ifThenElse_5645
                                                                  [f_nullList_5648
                                                                    v3_shape_tail_157_5541]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_159_5544
                                                                    [(lam SCRIPT_INFO_5545
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_159_5544]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_5539
                                                                    (lam choose_data_case_5552
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5551
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5550
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5549
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5548
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5547
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_5555
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5649
                                                                    v3_txinfo_pair_5555]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_5558
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_txinfo_fields_5558]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_5560
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_80_5560]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_5562
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_82_5562]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_84_5564
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_84_5564]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_86_5566
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_86_5566]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_88_5568
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_88_5568]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_90_5570
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_90_5570]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_92_5572
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_92_5572]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_94_5574
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_94_5574]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_96_5576
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_96_5576]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_98_5578
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_98_5578]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_100_5580
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_100_5580]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_102_5582
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_102_5582]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_104_5584
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_104_5584]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_106_5586
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_106_5586]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_108_5588
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_108_5588]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_108_5588]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_5545
                                                                    (lam choose_data_case_5597
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5596
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5595
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5594
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5593
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5592
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_5600
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5649
                                                                    v3_si_pair_5600]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_5603
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_si_fields_5603]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_59_5605
                                                                    [(lam CURRENT_SPENDING_UTXO_5606
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_59_5605]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_61_5608
                                                                    [(lam v3_maybeDatum_5609
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_61_5608]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_5609
                                                                    (lam choose_data_case_5616
                                                                    (con integer 0))
                                                                    (lam choose_data_case_5615
                                                                    (con integer 1))
                                                                    (lam choose_data_case_5614
                                                                    (con integer 2))
                                                                    (lam choose_data_case_5613
                                                                    (con integer 3))
                                                                    (lam choose_data_case_5612
                                                                    (con integer 4))
                                                                    (lam choose_data_case_5611
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_5619
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5649
                                                                    v3_md_pair_5619]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_5622
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_md_fields_5622]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_43_5624
                                                                    [(lam D_DATUM_5625
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [f_nullList_5648
                                                                    v3_shape_tail_43_5624]
                                                                    (delay
                                                                    [(lam ash_pc_pair_7_5639
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_5649
                                                                    ash_pc_pair_7_5639]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_5645
                                                                    [(builtin equalsData)
                                                                    [f_headList_5646
                                                                    [f_sndPair_5650
                                                                    ash_pc_pair_7_5639]]
                                                                    [(builtin bData)
                                                                    (con bytestring #abababababababababababababababababababababababababababab)]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    [f_headList_5646
                                                                    [f_sndPair_5650
                                                                    [(builtin unConstrData)
                                                                    [f_headList_5646
                                                                    [f_sndPair_5650
                                                                    [(builtin unConstrData)
                                                                    [f_headList_5646
                                                                    [(builtin unListData)
                                                                    [f_headList_5646
                                                                    [f_tailList_5647
                                                                    [f_tailList_5647
                                                                    v3_txinfo_fields_5558]]]]]]]]]]]]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5646
                                                                    v3_md_fields_5622]])
                                                                    [f_tailList_5647
                                                                    v3_md_fields_5622]])]))
                                                                    [f_sndPair_5650
                                                                    v3_md_pair_5619]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_5609]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5646
                                                                    v3_shape_tail_59_5605]])
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_59_5605]])]))
                                                                    [f_headList_5646
                                                                    v3_si_fields_5603]])
                                                                    [f_tailList_5647
                                                                    v3_si_fields_5603]])]))
                                                                    [f_sndPair_5650
                                                                    v3_si_pair_5600]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_5545]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_106_5586]])]))
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_104_5584]])]))
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_102_5582]])]))
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_100_5580]])]))
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_98_5578]])]))
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_96_5576]])]))
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_94_5574]])]))
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_92_5572]])]))
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_90_5570]])]))
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_88_5568]])]))
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_86_5566]])]))
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_84_5564]])]))
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_82_5562]])]))
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_80_5560]])]))
                                                                    [f_tailList_5647
                                                                    v3_txinfo_fields_5558]])]))
                                                                    [f_sndPair_5650
                                                                    v3_txinfo_pair_5555]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_5539]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_5646
                                                                    v3_shape_tail_157_5541]])
                                                                    [f_tailList_5647
                                                                    v3_shape_tail_157_5541]])]))
                                                             [f_headList_5646
                                                               v3_shape_tail_155_5538]])
                                                          [f_tailList_5647
                                                            v3_shape_tail_155_5538]])]))
                                                 [f_headList_5646
                                                   v3_ctx_fields_5536]])
                                              [f_tailList_5647
                                                v3_ctx_fields_5536]])]))
                                     [f_sndPair_5650 v3_ctx_pair_5533]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])