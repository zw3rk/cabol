(** reg_D4 — DEF-D-04: [tails_to] diverged for [count <= 0]: the walk
    recursed on [index - 1] forever (never reaching the [index = 0] leaf),
    generating unbounded [_s<N>] binder names. Unreachable from the public
    API today — the sole caller passes the canonical
    [P.TxInfo.valid_range = 7] — so the guard is asserted directly against
    a compiled copy of the module: [count] below 1 now raises
    [Invalid_argument "tails_to"] instead of diverging, and [count = 1]
    still builds the single binding step without derived names.

    Note: if the guard regresses, the [count <= 0] assertions hang rather
    than fail — divergence is the pre-fix behavior. *)

open OUnit2

module F = Residual_sc_fragment_testable
module C = Cabol_cps.Cps_ast

let source_file = "test/backend/reg_D4_tails_to_guard.ml"

let loc line col : Cabol_common.Ast.loc =
  { filename = source_file; line_start = line; line_end = line;
    col_start = col; col_end = col + 4 }

let site name line = { F.stable_name = name; loc = loc line 2 }

let scope () =
  match F.make_scope "reg-d4-scope" with
  | Ok s -> s
  | Error e -> assert_failure (F.error_code e ^ ": " ^ F.error_message e)

let unit_fragment site =
  match F.unit_success ~scope:(scope ()) ~site with
  | Ok f -> f
  | Error e -> assert_failure (F.error_code e ^ ": " ^ F.error_message e)

let builder () =
  match
    F.builder ~scope:(scope ()) ~context_var:"ctx"
      ~success:(unit_fragment (site "d4-done" 30))
      [ site "d4-site" 31 ]
  with
  | Ok b -> b
  | Error e -> assert_failure (F.error_code e ^ ": " ^ F.error_message e)

let sp = F.span (site "d4-site" 31)

let body_term =
  Cabol_backend.Cps_builder.halt sp (Cabol_backend.Cps_builder.unit sp)

let test_count_below_one_raises _ =
  let b = builder () in
  assert_raises (Invalid_argument "tails_to")
    (fun () ->
       ignore (F.tails_to b sp ~from_var:"fields" ~count:0 ~k:"k" ~var:"v"
                  body_term));
  assert_raises (Invalid_argument "tails_to")
    (fun () ->
       ignore (F.tails_to b sp ~from_var:"fields" ~count:(-3) ~k:"k"
                  ~var:"v" body_term))

let test_count_one_builds_binding_step _ =
  let b = builder () in
  match
    F.tails_to b sp ~from_var:"fields" ~count:1 ~k:"k" ~var:"v" body_term
  with
  | Error e -> assert_failure (F.error_code e ^ ": " ^ F.error_message e)
  | Ok term ->
      let rec unwrapped t =
        match t with
        | C.TLetCont (k, _params, _body, rest) -> k :: unwrapped rest
        | C.TLocated (_, t) -> unwrapped t
        | _ -> []
      in
      assert_equal [ "k" ] (unwrapped term)

let suite =
  "reg_D4_tails_to_guard"
  >::: [ "count below one raises Invalid_argument" >::
         test_count_below_one_raises;
         "count one builds the binding step" >::
         test_count_one_builds_binding_step;
       ]

let () = run_test_tt_main suite
