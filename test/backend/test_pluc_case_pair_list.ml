(* PV11b: Pair/List/Integer/Unit case semantics against the real pluc.

   The reference evaluator implements UPLC 1.1.0 "casing constants"
   (probed against pluc 0.2.0; see the PV11b probe matrix):
   - Pair: exactly 1 branch, applied to (fst, snd);
   - List: 1-2 branches; nonempty applies branch 0 to (head, tail),
     empty takes branch 1 as-is and fails with only 1 branch;
   - Integer: the value is a bounds-checked branch index, taken as-is;
   - Unit: exactly 1 branch, taken as-is;
   - anything else fails; only the chosen branch is evaluated.

   Each row runs the same closed program through pluc
   ([Pluc_process], exit code plus printed value/costs) and through
   [Eval_reference.run], and requires agreement: both succeed (with
   pluc's printed value pinned for integer results) or both fail.
   A disagreement means the in-tree evaluator diverges from pluc and
   would mis-qualify optimizer output. Skipped when pluc is not on
   PATH. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Pluc = Cabol_backend.Pluc_process
module Ref = Cabol_backend.Eval_reference

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

(* Like the F2 arity test, the program takes the runner's dummy Data
   argument and ignores it, so pluc's [--arg] application always lands
   on a lambda. *)
let mk_program term =
  U.mk_program ~version:(1, 1, 0)
    (U.Lambda (U.Name ("ignored", 0), term))

(* The reference evaluator runs the bare case: pluc's dummy argument
   never reaches it. *)
let mk_ref_program term = U.mk_program ~version:(1, 1, 0) term

(** pluc-faithful text rendering for exactly the shapes this suite uses.
    The production pretty-printer wraps nested constants ([(con (pair
    integer integer) ((con integer 3), (con integer 4)))]) but pluc
    0.2.0 only parses bare literals in composite constants ([(3, 4)],
    [[1,2,3]]), so programs are rendered here instead of with
    [Uplc_pp.pp_program]. Anything outside the suite's shapes is a test
    bug and fails loudly. *)
let pp_ty ty = Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_builtin_type ty

(** Bare payload literals for the inside of composite constants. *)
let rec pluc_payload = function
  | U.Integer z -> Z.to_string z
  | U.Bool b -> if b then "True" else "False"
  | U.Unit -> "()"
  | U.Data (U.I z) -> Printf.sprintf "(I %s)" (Z.to_string z)
  | U.Pair (_, _, c1, c2) ->
      Printf.sprintf "(%s, %s)" (pluc_payload c1) (pluc_payload c2)
  | U.List (_, cs) ->
      Printf.sprintf "[%s]" (String.concat "," (List.map pluc_payload cs))
  | U.ByteString _ | U.String _ | U.Data _ ->
      assert_failure "pluc_payload: shape outside this suite"

let pluc_datum = function
  | U.I z -> Printf.sprintf "I %s" (Z.to_string z)
  | d ->
      assert_failure
        (Printf.sprintf "pluc_datum: shape outside this suite: %s"
           (Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_data d))

let pluc_const = function
  | U.Integer z -> Printf.sprintf "(con integer %s)" (Z.to_string z)
  | U.Bool b -> Printf.sprintf "(con bool %s)" (if b then "True" else "False")
  | U.Unit -> "(con unit ())"
  | U.String s -> Printf.sprintf "(con string %S)" s
  | U.Data (U.I z) -> Printf.sprintf "(con data (I %s))" (Z.to_string z)
  | U.Data (U.DataList ds) ->
      Printf.sprintf "(con data (List [%s]))"
        (String.concat ", " (List.map pluc_datum ds))
  | U.Data _ -> assert_failure "pluc_const: data shape outside this suite"
  | U.Pair (t1, t2, _, _) as p ->
      Printf.sprintf "(con (pair %s %s) %s)" (pp_ty t1) (pp_ty t2)
        (pluc_payload p)
  | U.List (ty, _) as l ->
      Printf.sprintf "(con (list %s) %s)" (pp_ty ty) (pluc_payload l)
  | U.ByteString _ -> assert_failure "pluc_const: shape outside this suite"

let rec pluc_term = function
  | U.Var n -> U.textual_name n
  | U.Lambda (n, b) ->
      Printf.sprintf "(lam %s %s)" (U.textual_name n) (pluc_term b)
  | U.Apply (f, x) -> Printf.sprintf "[%s %s]" (pluc_term f) (pluc_term x)
  | U.Constant c -> pluc_const c
  | U.Force t -> Printf.sprintf "(force %s)" (pluc_term t)
  | U.Builtin b -> Printf.sprintf "(builtin %s)" (U.string_of_builtin b)
  | U.Case (s, bs) ->
      Printf.sprintf "(case %s %s)" (pluc_term s)
        (String.concat " " (List.map pluc_term bs))
  | U.Constr (tag, []) -> Printf.sprintf "(constr %d)" tag
  | U.Constr (tag, fields) ->
      Printf.sprintf "(constr %d %s)" tag
        (String.concat " " (List.map pluc_term fields))
  | U.Delay _ | U.Error | U.TLocated _ ->
      assert_failure "pluc_term: shape outside this suite"

let pp_program term =
  Printf.sprintf "(program 1.1.0 %s)\n"
    (pluc_term
       (match (mk_program term).U.term with
       | U.Lambda _ as lam -> lam
       | _ -> assert_failure "pp_program: wrapper shape changed"))

type pluc_outcome =
  | Success of string * int * int
  | Failure

(* Run one closed term through the real pluc with [--costs-stdout]. *)
let run_pluc ~label term =
  let arg = Pluc.data_constant (U.I Z.zero) in
  match
    Pluc.with_temp_files ~prefix:"pluc_case_pl_" (fun input _output ->
        match Pluc.try_write_text input (pp_program term) with
        | Error message -> Error message
        | Ok () ->
            let argv =
              Array.of_list
                ("pluc" :: Pluc.argv_costs_stdout ~arg ~input)
            in
            (match
               Pluc.run_contained ~program:"pluc" ~argv
                 ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                 ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0
                 ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                 ~output_bytes:Pluc.max_output_bytes
             with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> (
      match result.Pluc.status with
      | Pluc.Exited 0 -> (
          let lines =
            String.split_on_char '\n'
              (String.trim (Bytes.to_string result.Pluc.stdout))
          in
          match lines with
          | value :: costs :: _ -> (
              try
                Scanf.sscanf costs "({cpu: %d | mem: %d})" (fun cpu mem ->
                    Success (value, cpu, mem))
              with _ ->
                assert_failure
                  (label ^ ": cannot parse pluc costs line: " ^ costs))
          | _ -> assert_failure (label ^ ": unexpected pluc stdout shape"))
      | Pluc.Exited _ -> Failure
      | Pluc.Signaled signal ->
          assert_failure (Printf.sprintf "%s: pluc signaled %d" label signal))

let integer_result n = Printf.sprintf "(program 1.1.0 (con integer %d))" n

let lam2 n1 n2 var =
  U.Lambda (U.Name (n1, 0), U.Lambda (U.Name (n2, 0), U.Var (U.Name (var, 0))))

let case_of scrut branches = U.Case (U.Constant scrut, branches)

let int_const n = U.Constant (U.Integer (Z.of_int n))
let int_list_const ns =
  U.List (U.TyInteger, List.map (fun n -> U.Integer (Z.of_int n)) ns)

let pair_ints m n =
  U.Pair
    ( U.TyInteger,
      U.TyInteger,
      U.Integer (Z.of_int m),
      U.Integer (Z.of_int n) )

let head_error =
  (* [headList []]: fails when evaluated; as an unchosen branch it must
     never run (laziness check). *)
  U.Apply
    ( U.Force (U.Builtin U.HeadList),
      U.Constant (U.List (U.TyInteger, [])) )

type expectation =
  | Expect_int of int  (** success with this integer result *)
  | Expect_ok  (** success; value shape not pinned *)
  | Expect_fail

type row = string * U.constant * U.term list * expectation

let rows : row list =
  [
    (* Pair: exactly 1 branch, applied to (fst, snd). *)
    ( "pair fst",
      pair_ints 3 4,
      [ lam2 "a" "b" "a" ],
      Expect_int 3 );
    ( "pair snd",
      pair_ints 3 4,
      [ lam2 "a" "b" "b" ],
      Expect_int 4 );
    ("pair 0 branches", pair_ints 3 4, [], Expect_fail);
    ( "pair 2 branches",
      pair_ints 3 4,
      [ lam2 "a" "b" "a"; int_const 99 ],
      Expect_fail );
    ( "pair constant branch fails like an application",
      pair_ints 3 4,
      [ int_const 99 ],
      Expect_fail );
    (* List: cons branch applied to (head, tail). *)
    ( "nonempty list 1 branch takes head",
      int_list_const [ 1; 2; 3 ],
      [ lam2 "h" "t" "h" ],
      Expect_int 1 );
    ( "nonempty list 2 branches takes branch 0",
      int_list_const [ 1; 2; 3 ],
      [ lam2 "h" "t" "h"; int_const 99 ],
      Expect_int 1 );
    ( "nonempty list 3 branches fails",
      int_list_const [ 1; 2; 3 ],
      [ lam2 "h" "t" "h"; int_const 99; int_const 100 ],
      Expect_fail );
    ("nonempty list 0 branches fails", int_list_const [ 1; 2; 3 ], [], Expect_fail);
    (* List: empty takes branch 1 as-is, fails with 1 branch. *)
    ( "empty list 1 branch fails",
      int_list_const [],
      [ lam2 "h" "t" "h" ],
      Expect_fail );
    ( "empty list 2 branches takes branch 1 as-is",
      int_list_const [],
      [ lam2 "h" "t" "h"; int_const 99 ],
      Expect_int 99 );
    (* Laziness: the unchosen branch is never evaluated. *)
    ( "nonempty ignores failing branch 1",
      int_list_const [ 1; 2; 3 ],
      [ lam2 "h" "t" "h"; head_error ],
      Expect_int 1 );
    ( "empty ignores failing branch 0",
      int_list_const [],
      [ head_error; int_const 99 ],
      Expect_int 99 );
    (* Integer: bounds-checked index, taken as-is. *)
    ("integer 0 of 1", U.Integer Z.zero, [ int_const 10 ], Expect_int 10);
    ("integer 1 of 1 fails", U.Integer Z.one, [ int_const 10 ], Expect_fail);
    ( "integer 1 of 2",
      U.Integer Z.one,
      [ int_const 10; int_const 20 ],
      Expect_int 20 );
    ( "integer 2 of 2 fails",
      U.Integer (Z.of_int 2),
      [ int_const 10; int_const 20 ],
      Expect_fail );
    ( "negative integer fails",
      U.Integer (Z.minus_one),
      [ int_const 10 ],
      Expect_fail );
    (* Unit: exactly 1 branch, taken as-is. *)
    ("unit 1 branch", U.Unit, [ int_const 10 ], Expect_int 10);
    ("unit 0 branches", U.Unit, [], Expect_fail);
    ("unit 2 branches", U.Unit, [ int_const 10; int_const 20 ], Expect_fail);
    (* Wrong-type scrutinees: the optimizer's type judgement exists
       because these pick (or reject) branches where the corresponding
       builtin would fail. *)
    ( "Bool False with a pair branch takes branch 0",
      U.Bool false,
      [ lam2 "a" "b" "a" ],
      Expect_ok );
    ( "integer 1 with 2 branches takes branch 1",
      U.Integer Z.one,
      [ int_const 10; int_const 20 ],
      Expect_int 20 );
    ( "data with 1 branch fails",
      U.Data (U.I Z.zero),
      [ int_const 10 ],
      Expect_fail );
  ]

let check_row (label, scrut, branches, expected) =
  let term = case_of scrut branches in
  let pluc = run_pluc ~label term in
  let ref_outcome = Ref.run (mk_ref_program term) in
  match (pluc, expected, ref_outcome) with
  | Success (got, _, _), Expect_int want, Ref.Success _ ->
      assert_equal ~msg:(label ^ ": pluc value") ~printer:(fun s -> s)
        (integer_result want) got
  | Success (_, _, _), Expect_ok, Ref.Success _ -> ()
  | Failure, Expect_fail, (Ref.Failure _ | Ref.Unsupported _) -> ()
  | Success (got, _, _), Expect_fail, _ ->
      assert_failure (label ^ ": pluc must fail; got " ^ got)
  | Failure, (Expect_int _ | Expect_ok), _ ->
      let want_s =
        match expected with
        | Expect_int n -> string_of_int n
        | _ -> "success"
      in
      assert_failure
        (label ^ ": pluc must succeed with " ^ want_s
       ^ "; reference says "
       ^ Ref.string_of_outcome ref_outcome)
  | Success (got, _, _), _, (Ref.Failure _ | Ref.Unsupported _) ->
      assert_failure
        (label ^ ": reference must succeed like pluc; got " ^ got
       ^ " vs "
       ^ Ref.string_of_outcome ref_outcome)
  | Failure, _, Ref.Success _ ->
      assert_failure
        (label ^ ": reference must fail like pluc; reference says "
       ^ Ref.string_of_outcome ref_outcome)

let test_agreement _ctx =
  if pluc_on_path () then List.iter check_row rows
  else skip_if true "pluc not on PATH"

(* The applied shapes (branch applied to two constants) cost the same
   in pluc whether the scrutinee is a pair or a nonempty list, and the
   direct shape (empty-list branch taken as-is) costs the Bool-case
   direct shape: these pins document the per-call builtin savings the
   optimizer rewrites harvest. *)
let test_cost_shapes _ctx =
  if pluc_on_path () then (
    let costs label term =
      match run_pluc ~label term with
      | Success (_, cpu, mem) -> (cpu, mem)
      | Failure -> assert_failure (label ^ ": pluc must succeed")
    in
    let pair_costs =
      costs "pair fst"
        (case_of (pair_ints 3 4)
           [ lam2 "a" "b" "a" ])
    in
    let list_costs =
      costs "nonempty list"
        (case_of (int_list_const [ 1; 2; 3 ])
           [ lam2 "h" "t" "h" ])
    in
    assert_equal ~msg:"pair/list applied case cpu" (fst pair_costs)
      (fst list_costs);
    assert_equal ~msg:"pair/list applied case mem" (snd pair_costs)
      (snd list_costs);
    let direct_costs =
      costs "empty list branch as-is"
        (case_of (int_list_const [])
           [ lam2 "h" "t" "h"; int_const 99 ])
    in
    (* The wrapper lambda and dummy argument add the same overhead to
       every shape, so the applied-minus-direct delta cancels it: the
       matrix records 80100-48100 cpu and 600-400 mem for exactly this
       gap (one branch application to two constants). *)
    assert_equal ~msg:"applied-minus-direct cpu delta"
      32000
      (fst pair_costs - fst direct_costs);
    assert_equal ~msg:"applied-minus-direct mem delta" 200
      (snd pair_costs - snd direct_costs))
  else skip_if true "pluc not on PATH"

(* F2 same-source branch-application regressions (round-1 review):
   case branches that are not two nested lambdas — a bare builtin, a
   first lambda returning a builtin, traced variants, List [mkCons] —
   plus the two-lambda controls. One AST term feeds both runners, so
   pluc and the tracer see byte-identical sources (compounds are built
   with ordinary builtins, avoiding the printer's nested-constant
   dialect):

   - pluc succeeds and the reference evaluator returns the same value
     (bools pinned exactly; the list payload pinned exactly);
   - pluc [--trace] prints the trace exactly once and the tracer
     records exactly one [trace] saturation (the old fallback
     re-evaluated the branch and recorded two);
   - every branch builtin saturates exactly once in the tracer (the
     old fallback replayed the first closure body too);
   - the tracer's [apply]/[const] steps equal the evaluated syntax
     (the old fallback charged two synthetic applies and constants
     per replay).

   Priced CPU/memory equality (tracer total vs pluc total) is pinned
   by the exact per-probe pluc costs below together with these step
   and saturation counts, which are the complete price inputs; the
   campaign trace comparison re-verifies the priced totals. *)

module Branch = struct
  module Cost = Cabol_backend.Eval_cost

  let data_i n = U.Constant (U.Data (U.I (Z.of_int n)))

  let data_list ns =
    U.Constant (U.Data (U.DataList (List.map (fun n -> U.I (Z.of_int n)) ns)))

  let mkpairdata a b = U.Apply (U.Apply (U.Builtin U.MkPairData, a), b)
  let unlistdata t = U.Apply (U.Builtin U.UnListData, t)
  let equals_on a = U.Apply (U.Builtin U.EqualsData, a)
  let force_trace = U.Force (U.Builtin U.Trace)

  let trace_app msg payload =
    U.Apply (U.Apply (force_trace, msg), payload)

  let lam1 n body = U.Lambda (U.Name (n, 0), body)

  type probe = {
    label : string;
    scrut : U.term;
    branches : U.term list;
    expect_bool : bool option;
    expect_data_list : int list option;
    expect_pluc_cpu : int;
    expect_pluc_mem : int;
    expect_trace_calls : int;
    expect_saturations : (string * int) list;
    expect_apply : int;
    expect_const : int;
  }

  let pair_scrut = mkpairdata (data_i 7) (data_i 11)
  let list_scrut = unlistdata (data_list [ 7; 11; 13 ])
  let empty_unit = U.Constant U.Unit

  let probes : probe list =
    [
      (* Bare builtin branch: [(builtin equalsData)] saturated by the
         two components. Syntax on the evaluated path: wrapper apply,
         two mkPairData applies (3) and three constants (arg + two
         Data). *)
      {
        label = "pair bare builtin branch";
        scrut = pair_scrut;
        branches = [ U.Builtin U.EqualsData ];
        expect_bool = Some false;
        expect_data_list = None;
        expect_pluc_cpu = 1206189;
        expect_pluc_mem = 1133;
        expect_trace_calls = 0;
        expect_saturations = [ ("mkPairData", 1); ("equalsData", 1) ];
        expect_apply = 3;
        expect_const = 3;
      };
      (* First lambda returns a partial builtin: the body apply runs
         once, then the partial saturates on the second component. *)
      {
        label = "pair first lambda to builtin";
        scrut = pair_scrut;
        branches = [ lam1 "a" (equals_on (U.Var (U.Name ("a", 0)))) ];
        expect_bool = Some false;
        expect_data_list = None;
        expect_pluc_cpu = 1254189;
        expect_pluc_mem = 1433;
        expect_trace_calls = 0;
        expect_saturations = [ ("mkPairData", 1); ("equalsData", 1) ];
        expect_apply = 4;
        expect_const = 3;
      };
      (* Traced bare builtin: the trace saturates exactly once. *)
      {
        label = "pair traced builtin branch";
        scrut = pair_scrut;
        branches =
          [ trace_app (U.Constant (U.String "BRANCH")) (U.Builtin U.EqualsData) ];
        expect_bool = Some false;
        expect_data_list = None;
        expect_pluc_cpu = 1345687;
        expect_pluc_mem = 1665;
        expect_trace_calls = 1;
        expect_saturations =
          [ ("mkPairData", 1); ("trace", 1); ("equalsData", 1) ];
        expect_apply = 5;
        expect_const = 4;
      };
      (* First lambda returns a traced builtin. *)
      {
        label = "pair first lambda to traced builtin";
        scrut = pair_scrut;
        branches =
          [
            lam1 "a"
              (trace_app
                 (U.Constant (U.String "FIRST"))
                 (equals_on (U.Var (U.Name ("a", 0)))));
          ];
        expect_bool = Some false;
        expect_data_list = None;
        expect_pluc_cpu = 1393687;
        expect_pluc_mem = 1965;
        expect_trace_calls = 1;
        expect_saturations =
          [ ("mkPairData", 1); ("trace", 1); ("equalsData", 1) ];
        expect_apply = 6;
        expect_const = 4;
      };
      (* List [mkCons] branch on a nonempty list: the cons branch is
         applied to head and tail, rebuilding [7, 11, 13]. The empty
         branch constant is never evaluated. *)
      {
        label = "list bare mkCons branch";
        scrut = list_scrut;
        branches = [ U.Force (U.Builtin U.MkCons); empty_unit ];
        expect_bool = None;
        expect_data_list = Some [ 7; 11; 13 ];
        expect_pluc_cpu = 242395;
        expect_pluc_mem = 1064;
        expect_trace_calls = 0;
        expect_saturations = [ ("unListData", 1); ("mkCons", 1) ];
        expect_apply = 2;
        expect_const = 2;
      };
      (* Two-lambda controls: the compiler's shape, exact before and
         after the fix. *)
      {
        label = "pair two-lambda control";
        scrut = pair_scrut;
        branches =
          [
            U.Lambda
              ( U.Name ("a", 0),
                U.Lambda
                  ( U.Name ("b", 0),
                    U.Apply
                      ( equals_on (U.Var (U.Name ("a", 0))),
                        U.Var (U.Name ("b", 0)) ) ) );
          ];
        expect_bool = Some false;
        expect_data_list = None;
        expect_pluc_cpu = 1302189;
        expect_pluc_mem = 1733;
        expect_trace_calls = 0;
        expect_saturations = [ ("mkPairData", 1); ("equalsData", 1) ];
        expect_apply = 5;
        expect_const = 3;
      };
      {
        label = "list two-lambda control";
        scrut = list_scrut;
        branches =
          [
            U.Lambda
              ( U.Name ("h", 0),
                U.Lambda
                  ( U.Name ("t", 0),
                    U.Apply
                      ( U.Apply
                          ( U.Force (U.Builtin U.MkCons),
                            U.Var (U.Name ("h", 0)) ),
                        U.Var (U.Name ("t", 0)) ) ) );
            empty_unit;
          ];
        expect_bool = None;
        expect_data_list = Some [ 7; 11; 13 ];
        expect_pluc_cpu = 338395;
        expect_pluc_mem = 1664;
        expect_trace_calls = 0;
        expect_saturations = [ ("unListData", 1); ("mkCons", 1) ];
        expect_apply = 4;
        expect_const = 2;
      };
    ]

  let term_of probe = U.Case (probe.scrut, probe.branches)

  let count_traces text =
    let needle = "TRACE:" in
    let width = String.length text and step = String.length needle in
    let rec scan i acc =
      if i + step > width then acc
      else if String.sub text i step = needle then scan (i + step) (acc + 1)
      else scan (i + 1) acc
    in
    scan 0 0

  (* pluc with [--trace]: value + exact costs from stdout, trace
     occurrences from stderr. *)
  let run_pluc_trace ~label term =
    let arg = Pluc.data_constant (U.I Z.zero) in
    match
      Pluc.with_temp_files ~prefix:"pluc_case_branch_" (fun input _output ->
          match Pluc.try_write_text input (pp_program term) with
          | Error message -> Error message
          | Ok () ->
              let argv =
                Array.of_list
                  ("pluc" :: "--trace" :: "--costs-stdout" :: input
                  :: [ "--arg"; arg ])
              in
              (match
                 Pluc.run_contained ~program:"pluc" ~argv
                   ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                   ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0
                   ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                   ~output_bytes:Pluc.max_output_bytes
               with
              | Error failure -> Error (Pluc.contained_failure_message failure)
              | Ok result -> Ok result))
    with
    | Error message -> assert_failure (label ^ ": " ^ message)
    | Ok result -> (
        match result.Pluc.status with
        | Pluc.Exited 0 -> (
            let stdout = Bytes.to_string result.Pluc.stdout in
            let lines = String.split_on_char '\n' (String.trim stdout) in
            match lines with
            | value :: costs :: _ -> (
                try
                  Scanf.sscanf costs "({cpu: %d | mem: %d})"
                    (fun cpu mem ->
                      ( value,
                        cpu,
                        mem,
                        count_traces (Bytes.to_string result.Pluc.stderr) ))
                with _ ->
                  assert_failure
                    (label ^ ": cannot parse pluc costs line: " ^ costs))
            | _ -> assert_failure (label ^ ": unexpected pluc stdout shape"))
        | Pluc.Exited code ->
            assert_failure
              (Printf.sprintf "%s: pluc must succeed; exited %d" label code)
        | Pluc.Signaled signal ->
            assert_failure (Printf.sprintf "%s: pluc signaled %d" label signal))

  let check_probe probe =
    let term = term_of probe in
    let value, cpu, mem, pluc_traces = run_pluc_trace ~label:probe.label term in
    assert_equal ~msg:(probe.label ^ ": pluc trace occurrences")
      ~printer:string_of_int probe.expect_trace_calls pluc_traces;
    assert_equal ~msg:(probe.label ^ ": pluc cpu") ~printer:string_of_int
      probe.expect_pluc_cpu cpu;
    assert_equal ~msg:(probe.label ^ ": pluc mem") ~printer:string_of_int
      probe.expect_pluc_mem mem;
    (match probe.expect_bool with
    | Some b ->
        assert_equal ~msg:(probe.label ^ ": pluc value") ~printer:(fun s -> s)
          (Printf.sprintf "(program 1.1.0 (con bool %s))"
            (if b then "True" else "False"))
          value
    | None -> ());
    let ref_outcome = Ref.run (mk_ref_program term) in
    (match (probe.expect_bool, probe.expect_data_list, ref_outcome) with
    | Some b, _, Ref.Success (Ref.VConst (U.Bool got)) ->
        assert_equal ~msg:(probe.label ^ ": reference value") b got
    | None, Some ns, Ref.Success (Ref.VConst (U.List (_, items))) ->
        let got =
          List.map
            (function
              | U.Data (U.I z) -> Z.to_int z
              | _ -> assert_failure (probe.label ^ ": non-integer list item"))
            items
        in
        assert_equal ~msg:(probe.label ^ ": reference list payload")
          ~printer:(fun ns -> String.concat "," (List.map string_of_int ns))
          ns got
    | _, _, _ ->
        assert_failure
          (Printf.sprintf "%s: reference value mismatch: %s" probe.label
             (Ref.string_of_outcome ref_outcome)));
    let trace =
      Cost.run_program (mk_program term) [ U.Data (U.I Z.zero) ]
    in
    let steps name =
      match List.assoc_opt name trace.Cost.steps with
      | Some n -> n
      | None -> assert_failure (probe.label ^ ": no " ^ name ^ " steps")
    in
    assert_equal ~msg:(probe.label ^ ": tracer apply steps")
      ~printer:string_of_int probe.expect_apply (steps "apply");
    assert_equal ~msg:(probe.label ^ ": tracer const steps")
      ~printer:string_of_int probe.expect_const (steps "const");
    let saturation_count name =
      List.fold_left
        (fun acc (call : Cost.builtin_call) ->
          if call.Cost.name = name then acc + 1 else acc)
        0 trace.Cost.calls
    in
    List.iter
      (fun (name, want) ->
        assert_equal ~msg:(probe.label ^ ": " ^ name ^ " saturations")
          ~printer:string_of_int want (saturation_count name))
      probe.expect_saturations;
    assert_equal ~msg:(probe.label ^ ": tracer trace calls")
      ~printer:string_of_int probe.expect_trace_calls
      (saturation_count "trace")

  let test_same_source _ctx =
    if pluc_on_path () then List.iter check_probe probes
    else skip_if true "pluc not on PATH"
end

let suite =
  "pluc pair list integer unit case agreement" >::: [
    "pluc and the reference evaluator agree on every probe row"
    >:: test_agreement;
    "applied and direct case shapes cost what the matrix records"
    >:: test_cost_shapes;
    "same-source branch application matches pluc exactly"
    >:: Branch.test_same_source;
  ]

let () = run_test_tt_main suite
