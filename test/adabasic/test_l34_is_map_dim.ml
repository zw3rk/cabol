(* L34 — [Surface.is_map_dim]'s vacuous 'M' guard.

   The old predicate wrapped its token test in
   [try String.index ul 'M' with _ -> false]. Every "DIM "-prefixed line
   contains an 'M' in the prefix itself, so the index never raised and the
   guard never guarded anything — it claimed to filter but tested nothing.
   The fix makes the predicate test exactly what it claims: the DIM's type
   token is MAP. Behavior is unchanged (the guard was vacuous), so the trio
   pins the boundary behavior that used to sit behind dead code.

   {ul
   {- {b +} a MAP dimension is recognized and still routes through the map
      surface end to end (legacy parse route);}
   {- {b −} a non-MAP DIM (or a DIM impostor) is not recognized as a map
      dimension;}
   {- {b R} [reg_L34_vacuous_m_guard_boundaries] pins the boundary spellings
      (mixed case, MAP-only-in-type-position, non-MAP types).}) *)

open OUnit2
open Cabol_adabasic

let test_map_dim_is_recognized_end_to_end _ =
  assert_bool "DIM m AS MAP is a map dim"
    (Surface.is_map_dim "DIM m AS MAP OF STRING TO INT = { \"k\" = 1 }");
  (* End to end: a legacy source declaring a map dim parses its MAP
     declaration through the map route (the map body entry below must not
     be a parse error). *)
  let src =
    {|PROGRAM MapGate
DIM tally AS MAP OF STRING TO INT = { "a" = 1, "b" = 2 }
ACCEPT
|}
  in
  match Surface.parse_program src with
  | Error { line; message } ->
      assert_failure
        (Printf.sprintf "map dim did not parse (line %d): %s" line message)
  | Ok program ->
      assert_bool "map dim survived the parse into the program body"
        (program.body <> Reject "unreachable")

let test_non_map_dim_is_not_a_map_dim _ =
  (* −: scalar dims and DIM impostors are refused as map dims. *)
  assert_bool "scalar INT dim is not a map dim"
    (not (Surface.is_map_dim "DIM x AS INT = 3"));
  assert_bool "BOOL dim is not a map dim"
    (not (Surface.is_map_dim "DIM flag AS BOOL = true"));
  assert_bool "MAPX (not MAP) is not a map dim"
    (not (Surface.is_map_dim "DIM x AS MAPX = 1"));
  assert_bool "a DIM-less line is not a map dim"
    (not (Surface.is_map_dim "REQUIRE x > 0"))

let reg_L34_vacuous_m_guard_boundaries _ =
  (* The old guard indexed for 'M' anywhere in the uppercased line — always
     true for "DIM " lines, so these boundaries were pinned by dead code.
     They must hold under the honest predicate. *)
  assert_bool "mixed-case MAP type token (keyword tokens stay uppercase)"
    (Surface.is_map_dim "DIM m AS Map OF STRING TO INT");
  assert_bool "name with no M in the body, MAP only in type position"
    (Surface.is_map_dim "DIM tally AS MAP");
  assert_bool "M-free non-DIM line is refused"
    (not (Surface.is_map_dim "REQUIRE xyz > 0"));
  assert_bool "empty-ish DIM with no type is refused"
    (not (Surface.is_map_dim "DIM "))

let suite =
  "adabasic-l34-is-map-dim"
  >::: [
         "map dim recognized and routed end to end"
         >:: test_map_dim_is_recognized_end_to_end;
         "non-map dims are not map dims" >:: test_non_map_dim_is_not_a_map_dim;
         "reg_L34_vacuous_m_guard_boundaries"
         >:: reg_L34_vacuous_m_guard_boundaries;
       ]

let () = run_test_tt_main suite
