(program 1.1.0
[(lam f_ifThenElse_21925
   [(lam f_headList_21926
      [(lam f_tailList_21927
         [(lam f_nullList_21928
            [(lam f_fstPair_21929
               [(lam f_sndPair_21930
                  [(lam Z_21919
                     (lam ctx_0
                       (force
                         [f_ifThenElse_21925
                           [(builtin equalsInteger)
                             [(force (builtin chooseData))
                               ctx_0
                               (lam choose_data_case_21648 (con integer 0))
                               (lam choose_data_case_21647 (con integer 1))
                               (lam choose_data_case_21646 (con integer 2))
                               (lam choose_data_case_21645 (con integer 3))
                               (lam choose_data_case_21644 (con integer 4))
                               (lam choose_data_case_21643 (con integer 5))]
                             (con integer 0)]
                           (delay
                             [(lam v3_ctx_pair_21651
                                (force
                                  [f_ifThenElse_21925
                                    [(builtin equalsInteger)
                                      [f_fstPair_21929 v3_ctx_pair_21651]
                                      (con integer 0)]
                                    (delay
                                      [(lam v3_ctx_fields_21654
                                         (force
                                           [f_ifThenElse_21925
                                             [f_nullList_21928
                                               v3_ctx_fields_21654]
                                             (delay (error))
                                             (delay
                                               [(lam v3_shape_tail_283_21656
                                                  [(lam SCRIPT_TRANSACTION_21657
                                                     (force
                                                       [f_ifThenElse_21925
                                                         [f_nullList_21928
                                                           v3_shape_tail_283_21656]
                                                         (delay (error))
                                                         (delay
                                                           [(lam v3_shape_tail_285_21659
                                                              [(lam ESCROW_REDEEMER_21660
                                                                 (force
                                                                   [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_285_21659]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_287_21662
                                                                    [(lam SCRIPT_INFO_21663
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_287_21662]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_TRANSACTION_21657
                                                                    (lam choose_data_case_21670
                                                                    (con integer 0))
                                                                    (lam choose_data_case_21669
                                                                    (con integer 1))
                                                                    (lam choose_data_case_21668
                                                                    (con integer 2))
                                                                    (lam choose_data_case_21667
                                                                    (con integer 3))
                                                                    (lam choose_data_case_21666
                                                                    (con integer 4))
                                                                    (lam choose_data_case_21665
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_pair_21673
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_21929
                                                                    v3_txinfo_pair_21673]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_txinfo_fields_21676
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_txinfo_fields_21676]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_208_21678
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_208_21678]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_210_21680
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_210_21680]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_212_21682
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_212_21682]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_214_21684
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_214_21684]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_216_21686
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_216_21686]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_218_21688
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_218_21688]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_220_21690
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_220_21690]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_222_21692
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_222_21692]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_224_21694
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_224_21694]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_226_21696
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_226_21696]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_228_21698
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_228_21698]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_230_21700
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_230_21700]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_232_21702
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_232_21702]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_234_21704
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_234_21704]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_236_21706
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_236_21706]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_236_21706]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    SCRIPT_INFO_21663
                                                                    (lam choose_data_case_21715
                                                                    (con integer 0))
                                                                    (lam choose_data_case_21714
                                                                    (con integer 1))
                                                                    (lam choose_data_case_21713
                                                                    (con integer 2))
                                                                    (lam choose_data_case_21712
                                                                    (con integer 3))
                                                                    (lam choose_data_case_21711
                                                                    (con integer 4))
                                                                    (lam choose_data_case_21710
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_si_pair_21718
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_21929
                                                                    v3_si_pair_21718]
                                                                    (con integer 1)]
                                                                    (delay
                                                                    [(lam v3_si_fields_21721
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_si_fields_21721]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_187_21723
                                                                    [(lam CURRENT_SPENDING_UTXO_21724
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_187_21723]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_189_21726
                                                                    [(lam v3_maybeDatum_21727
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_189_21726]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsInteger)
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    v3_maybeDatum_21727
                                                                    (lam choose_data_case_21734
                                                                    (con integer 0))
                                                                    (lam choose_data_case_21733
                                                                    (con integer 1))
                                                                    (lam choose_data_case_21732
                                                                    (con integer 2))
                                                                    (lam choose_data_case_21731
                                                                    (con integer 3))
                                                                    (lam choose_data_case_21730
                                                                    (con integer 4))
                                                                    (lam choose_data_case_21729
                                                                    (con integer 5))]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_pair_21737
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsInteger)
                                                                    [f_fstPair_21929
                                                                    v3_md_pair_21737]
                                                                    (con integer 0)]
                                                                    (delay
                                                                    [(lam v3_md_fields_21740
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_md_fields_21740]
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    [(lam v3_shape_tail_171_21742
                                                                    [(lam ESCROW_DATUM_21743
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    v3_shape_tail_171_21742]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_21926
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    ESCROW_REDEEMER_21660]]]]
                                                                    (con bytestring #52454c45415345)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [Z_21919
                                                                    (lam contains_rec_21907
                                                                    (lam elem_21908
                                                                    (lam lst_21909
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    lst_21909]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsData)
                                                                    elem_21908
                                                                    [f_headList_21926
                                                                    lst_21909]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [contains_rec_21907
                                                                    elem_21908
                                                                    [f_tailList_21927
                                                                    lst_21909]])]))]))))
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    ESCROW_DATUM_21743]]]]
                                                                    [(builtin unListData)
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_TRANSACTION_21657]]]]]]]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_21926
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    ESCROW_REDEEMER_21660]]]]
                                                                    (con bytestring #524546554e44)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [Z_21919
                                                                    (lam contains_rec_21882
                                                                    (lam elem_21883
                                                                    (lam lst_21884
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    lst_21884]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsData)
                                                                    elem_21883
                                                                    [f_headList_21926
                                                                    lst_21884]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [contains_rec_21882
                                                                    elem_21883
                                                                    [f_tailList_21927
                                                                    lst_21884]])]))]))))
                                                                    [f_headList_21926
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    ESCROW_DATUM_21743]]]
                                                                    [(builtin unListData)
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_TRANSACTION_21657]]]]]]]]]]]]]
                                                                    (delay
                                                                    (con unit ()))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_21926
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    ESCROW_REDEEMER_21660]]]]
                                                                    (con bytestring #415242495452415445)]
                                                                    (delay
                                                                    [(lam link_fields_cached_escrow_datum_1_21747
                                                                    [(lam time_lb_fields_21762
                                                                    [(lam time_range_start_21767
                                                                    [(lam time_lb_cl_data_21769
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(force
                                                                    (builtin chooseData))
                                                                    time_lb_cl_data_21769
                                                                    (lam choose_data_case_21775
                                                                    (con bool True))
                                                                    (lam choose_data_case_21774
                                                                    (con bool False))
                                                                    (lam choose_data_case_21773
                                                                    (con bool False))
                                                                    (lam choose_data_case_21772
                                                                    (con bool False))
                                                                    (lam choose_data_case_21771
                                                                    (con bool False))
                                                                    (lam choose_data_case_21770
                                                                    (con bool False))]
                                                                    (delay
                                                                    [(lam time_lb_cl_pair_21777
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    [f_sndPair_21930
                                                                    time_lb_cl_pair_21777]]
                                                                    (delay
                                                                    [(lam time_lb_cl_tag_21778
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsInteger)
                                                                    time_lb_cl_tag_21778
                                                                    (con integer 1)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    link_fields_cached_escrow_datum_1_21747]]]]]
                                                                    time_range_start_21767]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [Z_21919
                                                                    (lam contains_rec_21848
                                                                    (lam elem_21849
                                                                    (lam lst_21850
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    lst_21850]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsData)
                                                                    elem_21849
                                                                    [f_headList_21926
                                                                    lst_21850]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [contains_rec_21848
                                                                    elem_21849
                                                                    [f_tailList_21927
                                                                    lst_21850]])]))]))))
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    link_fields_cached_escrow_datum_1_21747]]]
                                                                    [(builtin unListData)
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_TRANSACTION_21657]]]]]]]]]]]]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    ESCROW_REDEEMER_21660]]]]]
                                                                    (con bytestring #504159)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    ESCROW_REDEEMER_21660]]]]]
                                                                    (con bytestring #524546554e44)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    (delay
                                                                    (con bool False))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsInteger)
                                                                    time_lb_cl_tag_21778
                                                                    (con integer 0)]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin lessThanInteger)
                                                                    [(builtin unIData)
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    link_fields_cached_escrow_datum_1_21747]]]]]
                                                                    [(builtin addInteger)
                                                                    time_range_start_21767
                                                                    (con integer 1)]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [Z_21919
                                                                    (lam contains_rec_21807
                                                                    (lam elem_21808
                                                                    (lam lst_21809
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [f_nullList_21928
                                                                    lst_21809]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsData)
                                                                    elem_21808
                                                                    [f_headList_21926
                                                                    lst_21809]]
                                                                    (delay
                                                                    (con bool True))
                                                                    (delay
                                                                    [contains_rec_21807
                                                                    elem_21808
                                                                    [f_tailList_21927
                                                                    lst_21809]])]))]))))
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    link_fields_cached_escrow_datum_1_21747]]]
                                                                    [(builtin unListData)
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_TRANSACTION_21657]]]]]]]]]]]]]
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    ESCROW_REDEEMER_21660]]]]]
                                                                    (con bytestring #504159)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))])
                                                                    (delay
                                                                    (force
                                                                    [f_ifThenElse_21925
                                                                    [(builtin equalsByteString)
                                                                    [(builtin unBData)
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    ESCROW_REDEEMER_21660]]]]]
                                                                    (con bytestring #524546554e44)]
                                                                    (delay
                                                                    (con bool False))
                                                                    (delay
                                                                    (con bool True))]))
                                                                    (delay
                                                                    (con bool False))])
                                                                    (delay
                                                                    (error))
                                                                    (delay
                                                                    (con unit ()))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_fstPair_21929
                                                                    time_lb_cl_pair_21777]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    time_lb_cl_data_21769]])
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    time_lb_fields_21762]]])
                                                                    [(builtin unIData)
                                                                    [f_headList_21926
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    [f_headList_21926
                                                                    time_lb_fields_21762]]]]]])
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    [f_headList_21926
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    [f_headList_21926
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_tailList_21927
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_TRANSACTION_21657]]]]]]]]]]]]]]]])
                                                                    [f_sndPair_21930
                                                                    [(builtin unConstrData)
                                                                    ESCROW_DATUM_21743]]])
                                                                    (delay
                                                                    (error))]))]))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_21926
                                                                    v3_md_fields_21740]])
                                                                    [f_tailList_21927
                                                                    v3_md_fields_21740]])]))
                                                                    [f_sndPair_21930
                                                                    v3_md_pair_21737]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    v3_maybeDatum_21727]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_21926
                                                                    v3_shape_tail_187_21723]])
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_187_21723]])]))
                                                                    [f_headList_21926
                                                                    v3_si_fields_21721]])
                                                                    [f_tailList_21927
                                                                    v3_si_fields_21721]])]))
                                                                    [f_sndPair_21930
                                                                    v3_si_pair_21718]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_INFO_21663]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))]))
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_234_21704]])]))
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_232_21702]])]))
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_230_21700]])]))
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_228_21698]])]))
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_226_21696]])]))
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_224_21694]])]))
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_222_21692]])]))
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_220_21690]])]))
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_218_21688]])]))
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_216_21686]])]))
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_214_21684]])]))
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_212_21682]])]))
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_210_21680]])]))
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_208_21678]])]))
                                                                    [f_tailList_21927
                                                                    v3_txinfo_fields_21676]])]))
                                                                    [f_sndPair_21930
                                                                    v3_txinfo_pair_21673]])
                                                                    (delay
                                                                    (error))]))
                                                                    [(builtin unConstrData)
                                                                    SCRIPT_TRANSACTION_21657]])
                                                                    (delay
                                                                    (error))]))
                                                                    (delay
                                                                    (error))]))
                                                                    [f_headList_21926
                                                                    v3_shape_tail_285_21659]])
                                                                    [f_tailList_21927
                                                                    v3_shape_tail_285_21659]])]))
                                                                [f_headList_21926
                                                                  v3_shape_tail_283_21656]])
                                                             [f_tailList_21927
                                                               v3_shape_tail_283_21656]])]))
                                                    [f_headList_21926
                                                      v3_ctx_fields_21654]])
                                                 [f_tailList_21927
                                                   v3_ctx_fields_21654]])]))
                                        [f_sndPair_21930 v3_ctx_pair_21651]])
                                    (delay (error))]))
                               [(builtin unConstrData) ctx_0]])
                           (delay (error))])))
                    (lam f_21920
                      [(lam x_21921
                         [f_21920 (lam v_21922 [x_21921 x_21921 v_21922])])
                        (lam x_21923
                          [f_21920 (lam v_21924 [x_21923 x_21923 v_21924])])])])
                 (force (force (builtin sndPair)))])
              (force (force (builtin fstPair)))])
           (force (builtin nullList))])
        (force (builtin tailList))])
     (force (builtin headList))])
  (force (builtin ifThenElse))])