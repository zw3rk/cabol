(** O3 source-map coverage of the five locked FC01 fixtures (ruling 25).

    Each locked fixture compiles at the default (O3) through its real
    public CLI. Its emitted map must decode with the repository's own
    V3 decoder, name exactly the compiled fixture, and retain at least
    the pinned [names] count (measured at the O3 default; full maps
    need -O1). *)

open OUnit2

module Map = Cabol_backend.Source_map_v3_reader

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root" else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let read_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
      really_input_string channel (in_channel_length channel))

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal -> 128 + signal
  | Unix.WSTOPPED signal -> 128 + signal

let run_cli exe args =
  let argv = Array.of_list (exe :: args) in
  let stdout_channel, stdin_channel, stderr_channel =
    Unix.open_process_args_full exe argv (Unix.environment ())
  in
  close_out stdin_channel;
  let buffer channel =
    let out = Buffer.create 1024 in
    (try while true do Buffer.add_channel out channel 4096 done with End_of_file -> ());
    Buffer.contents out
  in
  let stdout = buffer stdout_channel in
  let stderr = buffer stderr_channel in
  let status = status_code (Unix.close_process_full (stdout_channel, stdin_channel, stderr_channel)) in
  status, stdout, stderr

let test_fixture ~lang ~exe ~fixture ~map_args ~min_names _ =
  let exe = Filename.concat project_root exe in
  let fixture = Filename.concat project_root fixture in
  assert_bool ("missing CLI: " ^ exe) (Sys.file_exists exe);
  assert_bool ("missing fixture: " ^ fixture) (Sys.file_exists fixture);
  let uplc = Filename.temp_file ("o3-coverage-" ^ lang ^ "-") ".uplc" in
  let map_path = uplc ^ ".map" in
  Fun.protect
    ~finally:(fun () -> List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map_path ])
    (fun () ->
      let args = [ "compile"; fixture; "-o"; uplc ] @ map_args lang uplc map_path in
      let status, _, stderr = run_cli exe args in
      assert_equal ~printer:string_of_int ~msg:(lang ^ " compile exit: " ^ stderr) 0 status;
      assert_bool (lang ^ " wrote UPLC") (Sys.file_exists uplc);
      assert_bool (lang ^ " wrote map") (Sys.file_exists map_path);
      let uplc_text = read_file uplc in
      let map_text = read_file map_path in
      let decoded =
        match Map.validate_generated_text ~empty_policy:Map.Require_nonempty
                ~generated_text:uplc_text map_text with
        | Ok decoded -> decoded
        | Error error ->
            assert_failure (lang ^ " map is not valid V3: " ^ Map.error_to_string error)
      in
      let stats = decoded.Map.stats in
      let mappings = decoded.Map.named_mappings in
      assert_bool (lang ^ " map has named mappings") (mappings <> []);
      List.iter
        (fun (mapping : Map.named_mapping) ->
          assert_equal ~msg:(lang ^ " mapping source") ~printer:(fun s -> s)
            fixture mapping.Map.source)
        mappings;
      assert_bool
        (Printf.sprintf "%s O3 names %d below pinned %d" lang
           stats.Map.name_count min_names)
        (stats.Map.name_count >= min_names))

let source_map _ _ _ = [ "--source-map" ]

let karda_map _ _ map_path = [ "--map-output"; map_path ]

(** PV11b pair/list cases (gate r23 analysis, 2026-10-20): per-language
    vanished-name accounting below. Method: O3 maps at base 9484c7c8a
    vs this branch, decoded to (source span, name) pairs. Every
    vanished pair's span still maps under another name (mostly the
    pv11_pair_a/b and pv11_list_h/t uses, which keep the replaced
    projection's/read's location) except where noted; the floors are
    re-pinned only for names of removed builtin calls or generated
    temporaries, and no source occurrence loses all its map entries
    (zero dead spans in all five maps). *)

let suite =
  "o3-sourcemap-coverage" >::: [
    "cabol" >:: test_fixture ~lang:"cabol" ~exe:"_build/default/src/cabol.exe"
      ~fixture:"test/family/locked_fc01/family_vesting_claim.cabol"
      (* PV11b: 120 -> 119. Vanished: f_fstPair, f_nullList, f_sndPair,
         f_tailList (shared prelude bindings with no remaining call
         sites) and fstPair (the removed projection builtin leaf);
         all their spans survive under pv11_pair_a/b and pv11_list_h/t
         uses. Kept by attribution fixes: REDEEMER (a read justifying
         an otherwise-unused binder is no longer replaced, so
         dead-binding elimination keeps the binder and its declaration
         span) and CURRENT_SPENDING_UTXO / v3_maybeDatum (the list-case
         scrutinee takes the first replaced read's argument location
         when the null-test argument node is unlocated). *)
      (* O3 chooseData kind test, 2026-10-25: 119 -> 115. Vanished:
         choose_data_case (the binder of the 7-argument form's branch
         lambdas) and the kind constants 3, 4, 5 that R1 folds into
         Bool constants. Method: O3 maps with the pass on vs
         CABOL_DEBUG_UPLC_DISABLE=choosedata (off = 119 = the old
         floor), decoded to (source span, name) pairs; every vanished
         pair's span still maps under other names (zero dead spans in
         all five maps). *)
      (* O3 beta2 post-single-shot round, 2026-10-26: measured 50, floor
         NOT re-pinned (pending controller decision): 70 vanished
         pairs (65 v3_* lowering temporaries, the linkage binder
         SPENDING_REF, TX_INFO x2 and SPENDING_INFO x2); every
         vanished span still maps under another name (mostly
         pv11_pair_a/b and pv11_list_h/t uses) except the declaration
         spans 11:13 TX_INFO and 34:13 SPENDING_INFO (2 dead spans:
         their single-use redexes [(lam TX_INFO ...) pv11_list_h] and
         [(lam SPENDING_INFO ...) pv11_list_h] inline, removing the
         binders). 2 new pairs (pv11_pair_a/b at 50:15). Method: O3
         maps with the pass on vs CABOL_DEBUG_UPLC_DISABLE=beta2
         (off = 115 = the old floor), decoded to (source span, name)
         pairs with the repository's own V3 decoder.
         O3 beta2 span keeper, 2026-10-26: keeper renames the two
         pv11_list_h binders to TX_INFO/SPENDING_INFO, restoring the
         exact (11:13, TX_INFO) and (34:13, SPENDING_INFO) pairs plus
         the (46:7, TX_INFO)/(46:7, SPENDING_INFO) use pairs under
         their own names; floor re-pinned 115 -> 52 with zero dead
         spans (149 vanished pairs, every vanished span still maps
         under another name, mostly pv11 uses). Method: same on/off
         decode; disabled mode reproduces the old floor exactly. *)
      (* Lane 48: 52 -> 51. Vanished: CURRENT_SPENDING_UTXO (the
         preamble's spent-outref alias) at 46:7; the v3_kh_* names only
         renumber (_165/_166/_168 -> _203/_204/_206, same spans).
         Method: O3 maps head vs main 5230762c5 decoded to (source
         span, name) pairs with the repository's own V3 decoder:
         the vanished pair's span still maps under 38 other names and
         no source span loses all its entries (zero dead spans, zero
         new spans). The alias is compiler-generated (no source line
         declares it), so the floor moves to the measured 51. *)
      ~map_args:source_map ~min_names:51;
    "adabasic" >:: test_fixture ~lang:"adabasic"
      ~exe:"_build/default/src/adabasic/adabasic_main.exe"
      ~fixture:"test/family/locked_fc01/family_vesting_claim.abas"
      (* PV11b: 108 -> 106. Vanished: f_fstPair, f_headList, f_sndPair,
         f_tailList (unneeded shared preludes) and fstPair, sndPair
         (removed projection leaves); all spans survive. The
         elaborator temporary ep_pure_hd_95 keeps its span via the
         scrutinee read-arg carry.
         O3 code factoring, 2026-10-20: 106 -> 104. Vanished:
         ep_pure_mem_callback_233, ep_pure_mem_self_231,
         ep_pure_mem_xs_232 (elaborator-generated temporaries whose
         memoized reads the shared definition absorbs); every vanished
         span still maps under other names (zero dead spans). The new
         factor binder adds one named entry. *)
      (* O3 chooseData kind test, 2026-10-25: 106 -> 104 measured, at
         the floor. Vanished: choose_data_case and the f_ifThenElse
         prelude binding (no remaining call site); zero dead spans. *)
      (* O3 beta2 post-single-shot round, 2026-10-26: 104 -> 48.
         Vanished: 56 ep_pure_* elaborator temporaries (inlined
         single-use bindings). Method: O3 maps with the pass on vs
         CABOL_DEBUG_UPLC_DISABLE=beta2 (off = 104 = the old floor),
         decoded to (source span, name) pairs; every vanished span
         still maps under another name (zero dead spans).
         O3 beta2 span keeper, 2026-10-26: 46 claims on elaborator
         temporaries with explicit declaration entries restore their
         (span, name) pairs; floor re-pinned 48 -> 94 with zero dead
         spans (20 vanished pairs, every vanished span still maps
         under another name). Method: same on/off decode; disabled
         mode reproduces the old floor exactly. *)
      (* D2 reject-kind rule, 2026-11-05: 94 -> 80. Vanished: the
         f_chooseData shared prelude (no remaining call site) and 31
         kind-probe elaborator temporaries (12 ep_pure_hd_*,
         3 ep_pure_spent_ref_*, ep_pure_fst_210, ep_pure_int_222,
         ep_pure_sig_hd_162, 3 ep_pure_snd_*, 2 ep_pure_tl_* and the
         8 ep_pure_mem_* family); 18 same-family temporaries are
         gained by renumbering the surviving reads. Method: O3 maps
         from main 2a1de9037 exes vs this branch decoded to
         (source span, name) pairs with a Python V3 VLQ decode:
         32 vanished pairs, 18 gained pairs, zero dead spans. *)
      ~map_args:source_map ~min_names:80;
    "karda" >:: test_fixture ~lang:"karda"
      ~exe:"_build/default/src/karda/karda_main.exe"
      ~fixture:"test/family/locked_fc01/family_vesting_claim.karda"
      (* PV11 case+dropList, 2026-10-19: 104 -> 103; the rewritten
         programs no longer emit the shared f_ifThenElse prelude
         binding, so its one named map span is gone. Map still
         validates as V3 and names the fixture; verdicts unchanged
         per measure+guard equality. *)
      (* PV11b: 103 -> 101. Vanished: f_fstPair, f_headList, f_sndPair,
         f_tailList, fstPair, sndPair (unneeded preludes and removed
         projection leaves); all spans survive. The elaborator
         temporary lk_shape_head_9 keeps its span via the scrutinee
         read-arg carry. *)
      (* O3 chooseData kind test, 2026-10-25: 101 -> 96. Vanished:
         choose_data_case and the kind constants 2, 3, 4, 5 (R1 folds
         them into Bool constants); all spans survive. *)
      (* O3 beta2 post-single-shot round, 2026-10-26: 96 -> 41.
         Vanished: 60 lk_* lowering temporaries (inlined single-use
         bindings). Method: O3 maps with the pass on vs
         CABOL_DEBUG_UPLC_DISABLE=beta2 (off = 96 = the old floor),
         decoded to (source span, name) pairs; every vanished span
         still maps under another name (zero dead spans).
         O3 beta2 span keeper, 2026-10-26: 0 claims on this fixture
         (no explicit-declared var-arg redex inlined); count unchanged
         at 41 with zero dead spans; disabled mode still 96. *)
      (* D2 reject-kind rule, 2026-11-05: 41 -> 40. Vanished: the
         f_chooseData shared prelude plus the kind-probe temporaries
         lk_first_99, lk_prim_138 and lk_iv_170; the surviving reads
         renumber (gained lk_shape_int_218, lk_prim_134, lk_iv_166).
         Method: O3 maps from main 2a1de9037 exes vs this branch
         decoded to (source span, name) pairs: 7 vanished pairs,
         4 gained pairs, zero dead spans. *)
      (* Singleton-count fusion, 2026-11-13 (lane 84 item 3): 40 -> 37.
         Vanished: lk_len_self_86, lk_len_lst_88, lk_len_acc_89 — the
         fixpoint length-walk binders the fused count==1 singleton test
         no longer emits. Every occurrence of the 3 names sat at the
         inlined library-guard spans (library lines stamped under the
         user file; the fixture has 16 lines), so the floor counted
         fake coverage. The surviving reads renumber (gained
         lk_shape_int_210, lk_prim_126, lk_iv_158, lk_in_self_105,
         lk_in_lst_107, lk_in_acc_108, lk_in_head_111); the vanished
         real-position spans (line 4) still map under the renumbered
         names and every other vanished span re-maps to the combinator
         position (line 10): zero dead spans. Method: O3 maps from
         669fbce92 exes vs this branch decoded to (source span, name)
         pairs: 58 vanished pairs, 35 gained pairs. Attribution:
         8b871285c exes (item 2 only) still decode 40 names with zero
         names lost vs 669fbce92, so item 2 relocated spans only and
         the 40 -> 37 drop is item 3 alone; normalized item-2-vs-branch
         diff: 12 vanished pairs, 8 gained pairs, zero dead spans.
         Verdicts unchanged per the item-3 boundary regression
         (r2-singleton-count-boundary). *)
      (* Bytewise signatories walk, 2026-11-14 (lane 90 r2 item 4,
         7cbc43e24): 37 -> 36. Vanished: lk_in_head_111 — the walk-fix
         removes the length-28 enforcement (lk_in_raw/len/len_ok
         binders, already beta2-inlined as single-use), so head goes
         from two uses (equals + unBData/kind probe) to one (equals)
         and O3 beta2 inlines the single-use binding; its span is kept
         at the equals use site per the 2026-10-26 span keeper, and the
         name is a generated temporary, so no user span loses coverage
         (map validates V3, named mappings nonempty). The removed
         binders never survived O3 even before (single-use), hence net
         -1, not -4. Verdicts unchanged per the family purpose matrix
         (wrong-purpose rejects) and the pluc value battery.
         Strict/vector split, 2026-11-14 (same session): 36 -> 37.
         Scalar BEHash28 walks restore the length-28 enforcement, so
         head is multi-use again (kind probe + unBData) and survives
         O3 beta2; re-measured 37 names via the karda CLI on the
         fixture (map names array length, the test's own metric).
         Floor restored to the measured 37. *)
      ~map_args:karda_map ~min_names:37;
    "pascard" >:: test_fixture ~lang:"pascard"
      ~exe:"_build/default/src/pascard/pascard_main.exe"
      ~fixture:"test/family/locked_fc01/family_vesting_claim.pascard"
      (* PV11 case+dropList, 2026-10-19: 108 -> 107, same removed
         prelude span as karda above. *)
      (* PV11b: 107 -> 105. Vanished: f_fstPair, f_headList, f_sndPair,
         f_tailList, fstPair, sndPair (unneeded preludes and removed
         projection leaves); the single (generated 0:0) span survives. *)
      (* O3 chooseData kind test, 2026-10-25: 105 -> 101. Vanished:
         choose_data_case and the kind constants 3, 4, 5; the single
         span survives. *)
      (* O3 beta2 post-single-shot round, 2026-10-26: 101 -> 42.
         Vanished: 59 lowering temporaries (fh_/xtv_/cfl_/cp_/ct_*,
         inlined single-use bindings). Method: O3 maps with the pass
         on vs CABOL_DEBUG_UPLC_DISABLE=beta2 (off = 101 = the old
         floor), decoded to (source span, name) pairs; every vanished
         span still maps under another name (zero dead spans).
         O3 beta2 span keeper, 2026-10-26: 0 claims on this fixture;
         count unchanged at 42 with zero dead spans; disabled mode
         still 101. *)
      (* D2 reject-kind rule, 2026-11-05: 42 -> 40. Vanished: the
         f_chooseData shared prelude, the chooseData builtin leaf,
         and 11 kind-probe temporaries (bv_134, bv_153, bv_241,
         iv_75, iv_247, ls_128, self_142, sgxs_139, sgfd_140,
         sghv_147, sgtv_149); the surviving reads renumber (11
         same-family gains). Method: O3 maps from main 2a1de9037
         exes vs this branch decoded to (source span, name) pairs:
         13 vanished pairs, 11 gained pairs, zero dead spans. *)
      ~map_args:source_map ~min_names:40;
    "cardalog" >:: test_fixture ~lang:"cardalog"
      ~exe:"_build/default/src/cardalog/cardalog_main.exe"
      ~fixture:"test/family/locked_fc01/family_vesting_claim.clog"
      (* PV11b: 119 -> 118. Vanished: f_fstPair, f_sndPair, f_tailList,
         fstPair, sndPair (unneeded preludes and removed projection
         leaves); all spans survive. Restored by attribution fixes:
         f_headList (kept justifying reads keep the builtin alive, so
         its prelude is still hoisted) and the sixteen ll_r_*
         lowering temporaries (their spans re-lit via the scrutinee
         read-arg carry). *)
      (* O3 chooseData kind test, 2026-10-25: 118 -> 113. Vanished:
         choose_data_case and the kind constants 2, 3, 4, 5 at seven
         kind-test sites; all spans survive. *)
      (* O3 beta2 post-single-shot round, 2026-10-26: 113 -> 56.
         Vanished: 58 ll_r_* lowering temporaries (inlined single-use
         bindings). Method: O3 maps with the pass on vs
         CABOL_DEBUG_UPLC_DISABLE=beta2 (off = 113 = the old floor),
         decoded to (source span, name) pairs; every vanished span
         still maps under another name (zero dead spans).
         O3 beta2 span keeper, 2026-10-26: 0 claims on this fixture;
         count unchanged at 56 with zero dead spans; disabled mode
         still 113. *)
      (* D2 reject-kind rule, 2026-11-05: 56 -> 55. Vanished: the
         f_chooseData shared prelude, postshare, and 24 kind-probe
         ll_* lowering temporaries (ll_r_22, ll_r_147, ll_r_158,
         ll_r_176, ll_r_182, ll_r_188, ll_r_194, ll_r_200,
         ll_r_206, ll_r_212, ll_r_230, ll_r_236, ll_r_242,
         ll_r_248, ll_r_254, ll_r_260, ll_r_266, ll_r_281,
         ll_r_287, ll_r_319, ll_r_375, ll_self_273, ll_xs_274,
         ll_sat_275); the surviving reads renumber (24 same-family
         gains). Method: O3 maps from main 2a1de9037 exes vs this
         branch decoded to (source span, name) pairs: 39 vanished
         pairs, 29 gained pairs, zero dead spans. *)
      ~map_args:source_map ~min_names:55;
  ]

let () = run_test_tt_main suite
