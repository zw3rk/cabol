(* M25 (2026-09-12 defect campaign) — pluc cost/flat via the bounded runner.

   The old [pluc_costs] / [pluc_flat_encode] ran pluc through a raw
   [Sys.command] shell redirect: no timeout (a hung pluc wedged the compile
   forever), stderr discarded, and a PasCard-private cost-line parser
   duplicating the strict backend grammar. Both now route through
   [Flagship_process] / [Measurement_tools] (wall-clock timeout, live
   output policing, captured stderr, shared strict parser).

   Tests (test law +/−/R), all through the public [Pascard] facade with a
   fake pluc injected on PATH:
   + m25_pos_cost_and_flat_via_bounded_runner — cost units and blueprint
     flat bytes are still computed from a pluc that exits 0 (the
     pluc-availability-gated shape; without pluc everything stays honest).
   − m25_neg_hung_pluc_is_bounded — a pluc that hangs forever must not
     wedge the caller: [pluc_costs] returns [None] within the bounded
     runner budget, and a nonzero-exit pluc that still prints a cost line
     is refused (OX-I03 contract preserved).
   R reg_M25_bounded_pluc — the original repro contract kept passing:
     success / nonzero-with-cost / malformed / absent-pluc verdicts for
     [pluc_costs], plus a census that the raw [Sys.command] pluc redirect
     is gone from the route owner source. *)

open OUnit2

module P = Cabol_pascard.Pascard
module HP = Pascard_legacy_regression.Host_ir_compile
module Pascard_fixtures = Pascard_fixtures

let uplc = "(program 1.0.0 (con integer 1))"

let with_fake_pluc_on_path ~script f =
  let dir = Filename.temp_file "pascard_m25_fake_pluc_" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  let pluc_path = Filename.concat dir "pluc" in
  let oc = open_out pluc_path in
  output_string oc script;
  close_out oc;
  Unix.chmod pluc_path 0o700;
  let old_path = try Sys.getenv "PATH" with Not_found -> "" in
  Unix.putenv "PATH" (dir ^ ":" ^ old_path);
  Fun.protect
    ~finally:(fun () ->
      Unix.putenv "PATH" old_path;
      (try Sys.remove pluc_path with _ -> ());
      try Unix.rmdir dir with _ -> ())
    f

let with_pluc_absent f =
  let dir = Filename.temp_file "pascard_m25_empty_path_" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  let old_path = try Sys.getenv "PATH" with Not_found -> "" in
  Unix.putenv "PATH" dir;
  Fun.protect
    ~finally:(fun () ->
      Unix.putenv "PATH" old_path;
      try Unix.rmdir dir with _ -> ())
    f

let contains ~sub text =
  let n = String.length sub and m = String.length text in
  let rec go i =
    if i + n > m then false
    else if String.sub text i n = sub then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

(* Injected by the dune stanza — absence is a hard failure, not a skip. *)
let route_owner_source =
  match Sys.getenv_opt "PASCARD_M25_ROUTE_OWNER_SRC" with
  | Some p when Sys.file_exists p -> (
      let ic = open_in_bin p in
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () -> really_input_string ic (in_channel_length ic)))
  | Some p -> failwith ("PASCARD_M25_ROUTE_OWNER_SRC set but missing: " ^ p)
  | None ->
      failwith
        "PASCARD_M25_ROUTE_OWNER_SRC unset — run via @test/pascard/runtest \
         (injected test stanza)"

let success_pluc =
  "#!/bin/sh\ncase \"$1\" in\n--costs-stdout) printf '({cpu: 41 | mem: 7})\\n'; exit 0 ;;\n--echo) cat \"$4\" ;;\n*) exit 2 ;;\nesac\n"

let test_m25_pos_cost_and_flat_via_bounded_runner _ =
  with_fake_pluc_on_path ~script:success_pluc (fun () ->
      (* Cost: a clean exit 0 with the strict cost line yields units. *)
      (match P.pluc_costs uplc with
      | Some (41, 7) -> ()
      | Some (c, m) ->
          assert_failure
            (Printf.sprintf "success fake pluc: unexpected costs (%d,%d)" c m)
      | None -> assert_failure "success fake pluc: expected Some costs");
      (* Flat: the blueprint carries real (fake-pluc) compiledCode bytes and
         is not a stub. The compile + blueprint pipeline still works end to
         end through the bounded flat-encode path. *)
      let outcome = HP.compile_program (Pascard_fixtures.always_accept_ast ()) in
      (match outcome.Cabol_backend.Compile.artifacts with
      | None -> assert_failure "compile for blueprint failed"
      | Some _ ->
          (match P.blueprint_stub_json ~title:"M25" outcome with
          | None -> assert_failure "blueprint expected Some"
          | Some bp ->
              assert_bool "blueprint has compiledCode"
                (contains ~sub:"\"compiledCode\":\"" bp);
              assert_bool
                "blueprint is not a stub when flat encode succeeds"
                (contains ~sub:"\"pascardStub\":false" bp))));
  (* Availability gate kept honest: without pluc the blueprint stays a stub
     (no fake budget). *)
  with_pluc_absent (fun () ->
      let outcome = HP.compile_program (Pascard_fixtures.always_accept_ast ()) in
      match outcome.Cabol_backend.Compile.artifacts with
      | None -> assert_failure "compile (no pluc) failed"
      | Some _ ->
          (match P.blueprint_stub_json ~title:"M25-absent" outcome with
          | None -> assert_failure "blueprint expected Some (no pluc)"
          | Some bp ->
              assert_bool
                "blueprint without pluc stays a stub"
                (contains ~sub:"\"pascardStub\":true" bp)))

let test_m25_neg_hung_pluc_is_bounded _ =
  (* A hung pluc must not wedge the caller: the bounded runner reaps it at
     the timeout budget and [pluc_costs] returns [None]. (If this test ever
     hangs, the runner regressed to an unbounded invocation.) *)
  with_fake_pluc_on_path
    ~script:"#!/bin/sh\nsleep 600\n"
    (fun () ->
      match P.pluc_costs uplc with
      | None -> ()
      | Some (c, m) ->
          assert_failure
            (Printf.sprintf "hung pluc must not yield units (%d,%d)" c m));
  (* A nonzero-exit pluc that still prints a cost line is refused. *)
  with_fake_pluc_on_path
    ~script:
      "#!/bin/sh\ncase \"$1\" in\n--costs-stdout) printf '({cpu: 99 | mem: 9})\\n'; exit 1 ;;\n*) exit 2 ;;\nesac\n"
    (fun () ->
      match P.pluc_costs uplc with
      | None -> ()
      | Some (c, m) ->
          assert_failure
            (Printf.sprintf
               "nonzero-with-cost must not yield pluc-exunits (%d,%d)" c m))

let test_reg_M25_bounded_pluc _ =
  (* Original repro contract (OX-I03), kept passing through the bounded
     runner: success / malformed-output / absent-pluc verdicts. *)
  with_fake_pluc_on_path ~script:success_pluc (fun () ->
      assert_equal ~printer:(fun o -> match o with Some _ -> "Some" | None -> "None")
        (Some (41, 7)) (P.pluc_costs uplc));
  with_fake_pluc_on_path
    ~script:
      "#!/bin/sh\ncase \"$1\" in\n--costs-stdout) printf 'not-a-cost-line\\n'; exit 0 ;;\n*) exit 2 ;;\nesac\n"
    (fun () ->
      match P.pluc_costs uplc with
      | None -> ()
      | Some _ -> assert_failure "malformed cost output must not parse");
  with_pluc_absent (fun () ->
      match P.pluc_costs uplc with
      | None -> ()
      | Some _ -> assert_failure "absent pluc must fall back honestly (None)");
  (* Census: the raw [Sys.command] pluc redirect is gone from the route
     owner source (both cost and flat paths route through the bounded
     runner now). The census matches the stderr-discarding shell redirect
     shape, not the word in prose comments. *)
  assert_bool
    "route owner must not invoke pluc via raw Sys.command redirects"
    (not (contains ~sub:"2>/dev/null" route_owner_source))

let () =
  run_test_tt_main
    ("test-m25-bounded-pluc"
    >::: [
           "m25_pos_cost_and_flat_via_bounded_runner"
           >:: test_m25_pos_cost_and_flat_via_bounded_runner;
           "m25_neg_hung_pluc_is_bounded" >:: test_m25_neg_hung_pluc_is_bounded;
           "reg_M25_bounded_pluc" >:: test_reg_M25_bounded_pluc;
         ])
