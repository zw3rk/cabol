(* The explicit optimization request of [Compile.compile_from_cps]
   (F1 of the optflag review): the level is an argument of one call, never
   ambient state. Successive compiles, a compile that raises, and two
   threads overlapping on one domain must each see exactly their own level.

   The program is [Residual_sc_pred.compile_accept_all]: a residual without
   a source map, so the default route is force-raised to O3 by
   [BE-OPT-FORCE] and an explicit level visibly replaces that rule. *)

open OUnit2
module B = Cabol_backend
module Level = Cabol_common.Optimization_level

let effective (out : B.Compile.compile_outcome) =
  match out.B.Compile.artifacts with
  | Some a -> (a.B.Backend_artifacts.effective_optimization, a.uplc_text)
  | None -> assert_failure "compile produced no artifacts"

let compile ?requested_optimization () =
  effective (B.Residual_sc_pred.compile_accept_all_with ?requested_optimization ())

let show = Level.to_string

let assert_level msg expected (got, _) =
  assert_equal ~msg ~printer:show expected got

(* Baselines taken once, sequentially. *)
let base_default () = compile ()
let base_o0 () = compile ~requested_optimization:Level.O0 ()
let base_o1 () = compile ~requested_optimization:Level.O1 ()

let test_levels_differ _ =
  let d = base_default () and o0 = base_o0 () and o1 = base_o1 () in
  assert_level "absent: BE-OPT-FORCE raises the map-less residual" Level.O3 d;
  assert_level "explicit O0 replaces the raise" Level.O0 o0;
  assert_level "explicit O1 replaces the raise" Level.O1 o1;
  assert_bool "O0 and the default differ" (snd o0 <> snd d)

(* Successive compiles: a request never leaks into a later compile. *)
let test_successive_no_leak _ =
  let d = base_default () in
  ignore (compile ~requested_optimization:Level.O0 ());
  ignore (compile ~requested_optimization:Level.O2 ());
  let d' = compile () in
  assert_equal ~msg:"default after requests is unchanged" d d';
  assert_level "default level after requests" Level.O3 d'

(* A compile that raises leaves nothing behind. *)
let test_exception_no_leak _ =
  let d = base_default () in
  (try
     ignore
       (B.Residual_sc_pred.compile_accept_all_with
          ~requested_optimization:Level.O0 ());
     failwith "boom"
   with Failure _ -> ());
  assert_equal ~msg:"default after an exception" d (compile ())

(* Nested requests: the inner call has its own level, the outer is not
   affected because there is no shared state to restore. *)
let test_nested_independent _ =
  let outer = compile ~requested_optimization:Level.O0 () in
  let inner = compile ~requested_optimization:Level.O2 () in
  let outer' = compile ~requested_optimization:Level.O0 () in
  assert_level "outer" Level.O0 outer;
  assert_level "inner" Level.O2 inner;
  assert_equal ~msg:"outer after inner" outer outer'

(* Two threads on ONE domain, interleaved with a condition variable so the
   overlap is deterministic: each thread requests a different level, then
   waits until the other has requested its own, then compiles. Each result
   must carry its own level and equal its sequential baseline; a later
   unscoped compile still gets the default. *)
let test_overlapping_threads _ =
  let o0 = base_o0 () and o3 = compile ~requested_optimization:Level.O3 () in
  let m = Mutex.create () and c = Condition.create () in
  let ready = ref 0 in
  let barrier () =
    Mutex.lock m;
    incr ready;
    Condition.broadcast c;
    while !ready < 2 do Condition.wait c m done;
    Mutex.unlock m
  in
  let result_a = ref None and result_b = ref None in
  let worker level slot =
    Thread.create
      (fun () ->
        barrier ();
        for _ = 1 to 5 do
          Thread.yield ();
          slot := Some (compile ~requested_optimization:level ())
        done)
      ()
  in
  let ta = worker Level.O0 result_a in
  let tb = worker Level.O3 result_b in
  Thread.join ta;
  Thread.join tb;
  assert_equal ~msg:"thread A saw O0" (Some o0) !result_a;
  assert_equal ~msg:"thread B saw O3" (Some o3) !result_b;
  assert_level "unscoped compile after both threads" Level.O3 (compile ())

let () =
  run_test_tt_main
    ("requested optimization (explicit argument)"
     >::: [ "levels differ" >:: test_levels_differ;
            "successive compiles do not leak" >:: test_successive_no_leak;
            "exception does not leak" >:: test_exception_no_leak;
            "nested requests are independent" >:: test_nested_independent;
            "overlapping threads on one domain" >:: test_overlapping_threads ])
