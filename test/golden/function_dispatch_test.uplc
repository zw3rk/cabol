(program 1.1.0
[(lam f_ifThenElse_4662
   [(lam f_headList_4663
      [(lam f_tailList_4664
         [(lam f_nullList_4665
            [(lam f_fstPair_4666
               [(lam f_sndPair_4667
                  (lam ctx_0
                    (force
                      [f_ifThenElse_4662
                        [(builtin equalsInteger)
                          [(force (builtin chooseData))
                            ctx_0
                            (lam choose_data_case_4557 (con integer 0))
                            (lam choose_data_case_4556 (con integer 1))
                            (lam choose_data_case_4555 (con integer 2))
                            (lam choose_data_case_4554 (con integer 3))
                            (lam choose_data_case_4553 (con integer 4))
                            (lam choose_data_case_4552 (con integer 5))]
                          (con integer 0)]
                        (delay
                          [(lam v3_ctx_pair_4560
                             (force
                               [f_ifThenElse_4662
                                 [(builtin equalsInteger)
                                   [f_fstPair_4666 v3_ctx_pair_4560]
                                   (con integer 0)]
                                 (delay
                                   [(lam v3_ctx_fields_4563
                                      (force
                                        [f_ifThenElse_4662
                                          [f_nullList_4665 v3_ctx_fields_4563]
                                          (delay (error))
                                          (delay
                                            [(lam v3_shape_tail_129_4565
                                               [(lam D_TRANSACTION_4566
                                                  (force
                                                    [f_ifThenElse_4662
                                                      [f_nullList_4665
                                                        v3_shape_tail_129_4565]
                                                      (delay (error))
                                                      (delay
                                                        [(lam v3_shape_tail_131_4568
                                                           [(lam D_REDEEMER_4569
                                                              (force
                                                                [f_ifThenElse_4662
                                                                  [f_nullList_4665
                                                                    v3_shape_tail_131_4568]
                                                                  (delay
                                                                    (error))
                                                                  (delay
                                                                    [(lam v3_shape_tail_133_4571
                                                                    [(lam SCRIPT_INFO_4572
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_133_4571]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    D_TRANSACTION_4566
                                                                    (lam choose_data_case_4579
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4578
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4577
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4576
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4575
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4574
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_4582
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4666
                                                                    v3_txinfo_pair_4582]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_4585
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_txinfo_fields_4585]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_54_4587
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_54_4587]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_56_4589
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_56_4589]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_58_4591
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_58_4591]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_60_4593
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_60_4593]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_62_4595
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_62_4595]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_64_4597
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_64_4597]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_66_4599
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_66_4599]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_68_4601
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_68_4601]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_70_4603
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_70_4603]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_72_4605
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_72_4605]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_74_4607
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_74_4607]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_76_4609
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_76_4609]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_78_4611
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_78_4611]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_80_4613
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_80_4613]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_82_4615
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_82_4615]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_82_4615]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_4572
                                                                    (lam choose_data_case_4624
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4623
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4622
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4621
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4620
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4619
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_4627
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4666
                                                                    v3_si_pair_4627]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_4630
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_si_fields_4630]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_33_4632
                                                                    [(lam CURRENT_SPENDING_UTXO_4633
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_33_4632]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_35_4635
                                                                    [(lam v3_maybeDatum_4636
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_35_4635]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_4636
                                                                    (lam choose_data_case_4643
                                                                    (con integer 0))
                                                                    (lam choose_data_case_4642
                                                                    (con integer 1))
                                                                    (lam choose_data_case_4641
                                                                    (con integer 2))
                                                                    (lam choose_data_case_4640
                                                                    (con integer 3))
                                                                    (lam choose_data_case_4639
                                                                    (con integer 4))
                                                                    (lam choose_data_case_4638
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_4646
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_4666
                                                                    v3_md_pair_4646]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_4649
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_md_fields_4649]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_17_4651
                                                                    [(lam D_DATUM_4652
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [f_nullList_4665
                                                                    v3_shape_tail_17_4651]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [(builtin equalsByteString)
                                                                    [(builtin sha2_256)
                                                                    (con bytestring #68656c6c6f)]
                                                                    [(builtin sha2_256)
                                                                    (con bytestring #68656c6c6f)]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    (force
                                                                    [f_ifThenElse_4662
                                                                    [(builtin equalsInteger)
                                                                    [(builtin lengthOfByteString)
                                                                    (con bytestring #68656c6c6f)]
                                                                    (con integer 5)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4663
                                                                    v3_md_fields_4649]])
                                                                    [f_tailList_4664
                                                                    v3_md_fields_4649]])]))
                                                                    [f_sndPair_4667
                                                                    v3_md_pair_4646]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_4636]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4663
                                                                    v3_shape_tail_33_4632]])
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_33_4632]])]))
                                                                    [f_headList_4663
                                                                    v3_si_fields_4630]])
                                                                    [f_tailList_4664
                                                                    v3_si_fields_4630]])]))
                                                                    [f_sndPair_4667
                                                                    v3_si_pair_4627]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_4572]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_80_4613]])]))
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_78_4611]])]))
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_76_4609]])]))
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_74_4607]])]))
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_72_4605]])]))
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_70_4603]])]))
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_68_4601]])]))
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_66_4599]])]))
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_64_4597]])]))
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_62_4595]])]))
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_60_4593]])]))
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_58_4591]])]))
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_56_4589]])]))
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_54_4587]])]))
                                                                    [f_tailList_4664
                                                                    v3_txinfo_fields_4585]])]))
                                                                    [f_sndPair_4667
                                                                    v3_txinfo_pair_4582]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    D_TRANSACTION_4566]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_4663
                                                                    v3_shape_tail_131_4568]])
                                                                    [f_tailList_4664
                                                                    v3_shape_tail_131_4568]])]))
                                                             [f_headList_4663
                                                               v3_shape_tail_129_4565]])
                                                          [f_tailList_4664
                                                            v3_shape_tail_129_4565]])]))
                                                 [f_headList_4663
                                                   v3_ctx_fields_4563]])
                                              [f_tailList_4664
                                                v3_ctx_fields_4563]])]))
                                     [f_sndPair_4667 v3_ctx_pair_4560]])
                                 (delay (error))]))
                            [(builtin unConstrData) ctx_0]])
                        (delay (error))])))
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])