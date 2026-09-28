(** reg_M17_M19 — 2026-09-12 review M17 + M19.

    M19 repro: [apply_content_changes] matched [change :: _] and dropped
    every change after the first — a didChange carrying several changes
    silently lost all but one. Changes now apply left to right.

    M17 repro: the LSP debug logger was always-on, appended to an
    unbounded [$HOME/.cabol-lsp.log], and the advertised CABOL_LSP_LOG
    knob was read by no code. The knob now gates logging (debug/1/true),
    defaults off, and the log rotates at 5 MiB.

    + multi-change didChange applies every change in order;
    − unknown knob values keep logging off (no surprise logging);
    R the original repro shapes (first-change-only drop; knob-driven
      logging state). *)

open OUnit2
module TDCCE = Lsp.Types.TextDocumentContentChangeEvent

let full_change text =
  TDCCE.create ~text ()

let ranged_change ~sl ~sc ~el ~ec text =
  let open Lsp.Types in
  let start_pos = Position.create ~line:sl ~character:sc in
  let end_pos = Position.create ~line:el ~character:ec in
  let range = Range.create ~start:start_pos ~end_:end_pos in
  TDCCE.create ~text ~range ()

let test_m19_multiple_changes_all_applied _ =
  (* Original repro: three changes, only the first used to survive. *)
  let changes =
    [
      full_change "line1\nline2\nline3\n";
      ranged_change ~sl:1 ~sc:0 ~el:1 ~ec:5 "LINE2";
      full_change "final\n";
    ]
  in
  let out =
    Cabol_lsp.Document_manager.apply_content_changes "old\n" changes
  in
  (* DEF-F-13: apply_content_changes now returns [None] when a ranged
     change is out of range; these are all in range, so [Some]. *)
  assert_equal ~msg:"M19: the LAST change must win (all applied in order)"
    (Some "final\n") out

let test_m19_incremental_then_full _ =
  let changes =
    [
      ranged_change ~sl:0 ~sc:3 ~el:0 ~ec:5 "PPY";
      full_change "replaced entirely\n";
    ]
  in
  let out =
    Cabol_lsp.Document_manager.apply_content_changes "happy\n" changes
  in
  assert_equal ~msg:"incremental then full collapses to the full text"
    (Some "replaced entirely\n") out

let test_m19_empty_change_list_is_identity _ =
  let out = Cabol_lsp.Document_manager.apply_content_changes "same\n" [] in
  assert_equal (Some "same\n") out

let test_m17_knob_gates_logging _ =
  (* Pure knob mapping — no environment mutation (OUnit env guard). *)
  let module L = Cabol_lsp.Lsp_logger in
  assert_bool "M17: CABOL_LSP_LOG=debug must enable logging"
    (L.parse_knob (Some "debug"));
  assert_bool "M17: CABOL_LSP_LOG=1 must enable logging"
    (L.parse_knob (Some "1"));
  assert_bool "M17: unknown CABOL_LSP_LOG value must not enable logging"
    (not (L.parse_knob (Some "verbose-noise")));
  assert_bool "M17: unset CABOL_LSP_LOG must leave logging off"
    (not (L.parse_knob None))

let () =
  run_test_tt_main
    ("reg-m17-m19-lsp-sync-and-logging"
    >::: [
           "M19: multiple changes all applied" >:: test_m19_multiple_changes_all_applied;
           "M19: incremental then full" >:: test_m19_incremental_then_full;
           "M19: empty change list is identity" >:: test_m19_empty_change_list_is_identity;
           "M17: CABOL_LSP_LOG gates logging" >:: test_m17_knob_gates_logging;
         ])
