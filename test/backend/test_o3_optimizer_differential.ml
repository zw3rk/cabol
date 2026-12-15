(** O3 UPLC-optimizer differential test (round 4, review R2 items 1-2, 4).

    A seeded generator of small well-typed closed UPLC terms built from
    the shapes [Totality.is_total] reasons about — lambdas and redexes
    with variable / application / constant arguments, partial builtins
    that can fail ([divideInteger], [headList]/[tailList],
    [unConstrData] …), PV11 [Case] on lists, pairs, bools, integers and
    Data with variable and lambda branches, 7-argument [chooseData]
    with constant and non-constant branches, [Force]/[Delay], traces —
    placed so that an optimizer move into an unselected branch would
    change the result (redex arguments consumed in a dead [Case]
    branch, unused bindings dropped by dead-binding elimination).

    For each term the reference evaluator must agree on: the term
    itself, O1, O3, and O3 with [CABOL_DEBUG_UPLC_DISABLE=beta2] (the
    in-process gate, applied in a forked child like the shrink and
    choosedata differentials). Success values must be equal and
    success-vs-failure must agree (failure messages may differ).

    Round 2 also generates repeated alpha-equivalent subtrees with
    free variables (same shape over different binders, swapped
    argument order, the compiler's chooseData emission over different
    data) plus the near-misses that must not group (a different
    free-variable structure, a lazy position, same-text binders): the
    factored helper must be equal at every call site on all four
    sides. Round 3 adds a slot-named prelude binding
    ([("factor_free", 0)]): the two occurrences place the prelude
    reference and the parameter in opposite positions, so a key that
    conflates slots with literal names diverges. Round 4 adds a de
    Bruijn reference across the prelude ([DB(2)] denoting it): helper
    insertion would rebind the index, so the pass must refuse.

    Fixed seeds pin every blocking reviewer witness from rounds 1-2
    (the r1 division and [Force] witnesses, the r2 [late_choose7],
    [late_case_list] and [late_case_data] programs) plus a table of
    [is_total] unit assertions for the new chooseData/Case rules, so a
    regression of any of the three totality rules fails fast even when
    the generator happens to miss the shape. Lane 34 adds the forced-
    ifThenElse and known-Bool-case rules the same way: unit pins for
    each rule and its near-misses, fixed seeds in discriminating
    wrappers, and generator atoms for both shapes. Lane 34 round 2
    restricts the forced-ifThenElse condition to KNOWN Bool by shape
    (Bool constant or saturated bool-returning-builtin application):
    total-non-Bool conditions are unit-pinned non-total, sit in the
    generator pool, and have dead-binding and strict fixed seeds, so
    the default run catches a relapse to the round-1 rule. Lane 34
    round 3 (review n3) adds explicit generator arms for the
    one-branch and three-branch Bool-builtin cases, a variable
    scrutinee, and the known-Bool forced ifThenElse with a failing
    delayed branch, each in a discriminating dead-binding wrapper,
    so the DEFAULT run reaches every new rule and every near-miss
    (the one-branch Bool-case rule was previously reached only by
    the fixed witness r4-case-bool-1branch).

    Seeded and reproducible. [O3_DIFF_SEEDS]/[O3_DIFF_START] resize the
    run (suite default 200 seeds, 0..199; the lane ran 0..999 in
    scratch). [O3_DIFF_LOG] names a file receiving counts and every
    divergence. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Opt = Cabol_uplc.Optimize
module O = Cabol_common.Optimization_level
module E = Cabol_backend.Eval_reference

let seeds =
  match Sys.getenv_opt "O3_DIFF_SEEDS" with
  | Some s -> (try int_of_string s with Failure _ -> 200)
  | None -> 200

let seed_start =
  match Sys.getenv_opt "O3_DIFF_START" with
  | Some s -> (try int_of_string s with Failure _ -> 0)
  | None -> 0

let log_path = Sys.getenv_opt "O3_DIFF_LOG"

(* Term builders (closed by construction; names carry unique stamps). *)

let uniq = ref 1000
let fresh prefix = incr uniq; U.Name (prefix, !uniq)
let var name = U.Var name
let app f x = U.Apply (f, x)
let int n = U.Constant (U.Integer (Z.of_int n))
let tru = U.Constant (U.Bool true)
let fls = U.Constant (U.Bool false)
let unit_const = U.Constant U.Unit
let str s = U.Constant (U.String s)
let force t = U.Force t
let delay t = U.Delay t
let force1 b = U.Force (U.Builtin b)
let case s bs = U.Case (s, bs)
let divide x y = app (app (U.Builtin U.DivideInteger) x) y
let add x y = app (app (U.Builtin U.AddInteger) x) y
let sub x y = app (app (U.Builtin U.SubtractInteger) x) y
let head_of t = app (force1 U.HeadList) t
let tail_of t = app (force1 U.TailList) t
let nil_int = U.Constant (U.List (U.TyInteger, []))
let cons_int h t = app (app (force1 U.MkCons) h) t
let pair_const =
  U.Constant (U.Pair (U.TyInteger, U.TyInteger, U.Integer Z.one, U.Integer (Z.of_int 2)))
let idata n = app (U.Builtin U.IData) (int n)
let i_data_const = U.Constant (U.Data (U.I Z.zero))

let choose_head = force1 U.ChooseData
let apply_n head args = List.fold_left app head args

(* A 7-argument chooseData site over [d] with five partial-builtin
   branches and seventh argument [extra] (the r2 late_choose7 core). *)
let choose7_partial d extra =
  let branch = app (U.Builtin U.DivideInteger) (int 1) in
  apply_n choose_head (d :: [ branch; branch; branch; branch; branch; extra ])

(* The compiler's real emission shape: six constant-returning lambdas. *)
let choose7_emission d extra =
  apply_n choose_head
    (d :: List.map (fun c -> U.Lambda (fresh "cd", int c)) [ 0; 1; 2; 3; 4 ] @ [ extra ])

(* Rule (a): force of a saturated forced-ifThenElse with a total
   condition and Delays of total terms. *)
let ite_force cond t e = force (apply_n (force1 U.IfThenElse) [ cond; delay t; delay e ])

let less x y = app (app (U.Builtin U.LessThanInteger) x) y

(* A total non-Bool builtin application (bytestring length of "a" is 1). *)
let len_of t = app (U.Builtin U.LengthOfByteString) t
let bs s = U.Constant (U.ByteString (Bytes.of_string s))

(* Rule (b'): case on a saturated Bool-returning builtin. *)
let case_bool_builtin x y b0 b1 = case (less x y) [ b0; b1 ]

(* Failing atoms: well-typed-argument builtins that abort at runtime. *)
let fail_div_zero = divide (int 1) (int 0)
let fail_head_empty = head_of nil_int
let fail_tail_empty = tail_of nil_int
let fail_unconstr = app (force1 U.UnConstrData) (idata 5)
let fail_force_const = force (int 0)
let fail_case_data = case i_data_const [ int 7 ]
let fail_case_string = case (str "s") [ int 7 ]
let fail_case_index = case (int 5) [ int 1; int 2 ]
let fail_choose7_partial = choose7_partial (idata 0) (int 0)
let fail_choose7_const =
  apply_n choose_head [ idata 0; int 0; int 1; int 2; int 3; int 4; int 0 ]

(* Rule (a) near-misses: each must stay non-total. *)
let fail_ite_bad_branch = ite_force (less (int 1) (int 2)) (int 2) fail_div_zero
let fail_ite_bad_cond = ite_force fail_div_zero (int 2) (int 3)
let fail_ite_nondelay_branch = force (apply_n (force1 U.IfThenElse) [ tru; int 1; int 2 ])

(* Rule (a) round-2 near-misses: the condition is total but NOT known
   Bool by shape — an integer constant, a variable (see the unit pin),
   a total integer sum, a total non-Bool builtin application — under a
   forced ifThenElse with total delayed branches. Each must stay
   non-total: the reference evaluator (and pluc) fail with
   "ifThenElse: non-bool condition", so a dead binding must keep the
   term (the round-1 rule erased it and flipped reject to accept). *)
let fail_ite_int_cond = ite_force (int 1) (int 2) (int 3)
let fail_ite_add_cond = ite_force (add (int 1) (int 2)) (int 2) (int 3)
let fail_ite_len_cond = ite_force (len_of (bs "a")) (int 2) (int 3)

(* Rule (b') near-misses: each must stay non-total. *)
let fail_case_bool_1branch = case (less (int 1) (int 2)) [ int 1 ]
let fail_case_bool_3branch = case (less (int 1) (int 2)) [ int 1; int 2; int 3 ]
let fail_case_bool_badtail = case (less (int 1) (int 2)) [ int 1; fail_div_zero ]
let fail_case_nonbool_scrut = case (add (int 1) (int 2)) [ int 1; int 2 ]
let fail_case_bool_partial = case (app (U.Builtin U.LessThanInteger) (int 1)) [ int 1; int 2 ]

let fail_atoms =
  [|
    fail_div_zero;
    fail_head_empty;
    fail_tail_empty;
    fail_unconstr;
    fail_force_const;
    fail_case_data;
    fail_case_string;
    fail_case_index;
    fail_choose7_partial;
    fail_choose7_const;
    fail_ite_bad_branch;
    fail_ite_bad_cond;
    fail_ite_nondelay_branch;
    fail_ite_int_cond;
    fail_ite_add_cond;
    fail_ite_len_cond;
    fail_case_bool_1branch;
    fail_case_bool_3branch;
    fail_case_bool_badtail;
    fail_case_nonbool_scrut;
    fail_case_bool_partial;
  |]

(* Total atoms of varied values. *)
let id_fn =
  let x = fresh "x" in
  U.Lambda (x, var x)

let list_head_value =
  let h = fresh "h" in
  let t = fresh "t" in
  case (cons_int (int 1) nil_int) [ U.Lambda (h, U.Lambda (t, var h)); int 0 ]

let ok_atoms =
  [|
    int 9;
    tru;
    unit_const;
    id_fn;
    divide (int 4) (int 2);
    add (int 1) (int 2);
    head_of (cons_int (int 7) nil_int);
    case tru [ int 1; int 2 ];
    list_head_value;
    apply_n choose_head [ idata 0; int 0; int 1; int 2; int 3; int 4 ];
    force (delay (int 5));
    ite_force (less (int 1) (int 2)) (int 2) (int 3);
    case_bool_builtin (int 1) (int 2) (int 4) (int 5);
  |]

(* Discriminating wrappers: redexes whose argument is evaluated eagerly
   but consumed in a dead branch (or dropped when unused). *)

(* [(lam z (case False 9 z)) f] *)
let w_dead_false f =
  let z = fresh "z" in
  app (U.Lambda (z, case fls [ int 9; var z ])) f

(* [(lam z (case True z 9)) f] *)
let w_dead_true f =
  let z = fresh "z" in
  app (U.Lambda (z, case tru [ var z; int 9 ])) f

(* [(lam u 9) f]: dropped by dead-binding elimination iff total. *)
let w_unused f =
  let u = fresh "u" in
  app (U.Lambda (u, int 9)) f

(* [(lam z (case False z z)) f]: two dead uses. *)
let w_dead_two f =
  let z = fresh "z" in
  app (U.Lambda (z, case fls [ var z; var z ])) f

(* [(lam z (add z 0)) f]: strict use — must agree either way. *)
let w_strict f =
  let z = fresh "z" in
  app (U.Lambda (z, add (var z) (int 0))) f

(* [(lam d (force d)) (delay f)]: evaluated either way. *)
let w_force_delay f =
  let d = fresh "d" in
  app (U.Lambda (d, force (var d))) (delay f)

(* [(lam z (case False 9 z)) (trace "t" f)] *)
let w_trace f =
  let z = fresh "z" in
  app (U.Lambda (z, case fls [ int 9; var z ])) (app (app (U.Builtin U.Trace) (str "t")) f)

(* A case on a pair constant with a variable branch, placed in a dead
   branch: [(lam z (case False 9 z)) (case pair f)]. *)
let w_pair_var_branch f_body =
  let fn = fresh "f" in
  let z = fresh "z" in
  app
    (U.Lambda (fn, app (U.Lambda (z, case fls [ int 9; var z ])) (case pair_const [ var fn ])))
    f_body

(* A var-headed application in a dead branch:
   [(lam f [(lam z (case False 9 z)) [f 0]]) (lam n (divide 1 n))]. *)
let w_var_head arg =
  let fn = fresh "f" in
  let z = fresh "z" in
  let ap = fresh "ap" in
  let n = fresh "n" in
  app
    (U.Lambda
       ( fn,
         app
           (U.Lambda (ap, app (U.Lambda (z, case fls [ int 9; var z ])) (var ap)))
           (app (var fn) arg) ))
    (U.Lambda (n, divide (int 1) (var n)))

let wrappers = [| w_dead_false; w_dead_true; w_unused; w_dead_two; w_force_delay; w_trace |]

(* Integer-typed atoms only: [w_strict] places its argument under
   [addInteger], so a bool/unit/lambda argument would be ill-typed
   (constant folding is sound only on well-typed input). *)
let int_atoms_ok =
  [|
    int 9;
    divide (int 4) (int 2);
    add (int 1) (int 2);
    head_of (cons_int (int 7) nil_int);
    case tru [ int 1; int 2 ];
    list_head_value;
    apply_n choose_head [ idata 0; int 0; int 1; int 2; int 3; int 4 ];
    force (delay (int 5));
  |]

let int_atoms_fail = [| fail_div_zero; fail_head_empty |]

let pick_int_atom rng =
  if Random.State.bool rng then int_atoms_ok.(Random.State.int rng (Array.length int_atoms_ok))
  else int_atoms_fail.(Random.State.int rng (Array.length int_atoms_fail))

(* A large open spine over [v] (well above the factoring floor, so two
   same-shape instances are a profitable shared definition): integer
   additions with distinct constants. *)
let big_add v =
  add
    (add (add v (int 1)) (add v (int 2)))
    (add (add v (int 3)) (add v (int 4)))

(* A large two-variable spine (the positional-soundness shape). *)
let big_add2 u v =
  add
    (add (add u (int 1)) (add v (int 2)))
    (add (add u (int 3)) (add v (int 4)))

(* An asymmetric two-variable spine: the two positions treat their
   variables differently, so swapping the arguments changes the value
   ([S 5 9 = -12], [S 9 5 = 4]). A positional mix-up is observable. *)
let big_sub2 u v =
  sub
    (add (add u (int 1)) (add u (int 2)))
    (add (add v (int 3)) (add v (int 4)))

(* Closed shared-subtree programs: the same open shape repeated over
   different free variables (one helper with positional arguments),
   plus the near-misses that must not group (different free-variable
   structure, a lazy position, same-text/different-unique binders) and
   the compiler's chooseData emission shape over different data. Every
   side must agree on the value. *)
let gen_shared rng =
  (* Bare two-parameter lambdas: the comparator probes closures with
     5 and 9, while the parameters stay free variables through every
     optimizer pass (an applied constant would be beta-inlined before
     factoring and the shapes would never meet). *)
  let a = fresh "sa" in
  let b = fresh "sb" in
  let closed body = U.Lambda (a, U.Lambda (b, body)) in
  match Random.State.int rng 9 with
  | 0 -> closed (add (big_add (var a)) (big_add (var b)))
  | 1 ->
      closed (add (big_add2 (var a) (var b)) (big_add2 (var b) (var a)))
  | 2 ->
      (* Near-miss: a different free-variable structure never groups. *)
      closed (add (big_add2 (var a) (var a)) (big_add2 (var a) (var b)))
  | 3 ->
      (* Near-miss: a lazy position never groups at the top; the inner
         bodies still share one helper. *)
      closed
        (force
           (case tru
              [ delay (big_add (var a)); delay (big_add (var b)) ]))
  | 4 ->
      (* Same text, different uniques: groups positionally, each call
         keeps its own variable. *)
      let x1 = fresh "x" in
      let x2 = fresh "x" in
      U.Lambda
        (x1, U.Lambda (x2, add (big_add (var x1)) (big_add (var x2))))
  | 5 ->
      (* Asymmetric positions: swapping the arguments changes the
         value ([S 5 9 - S 9 5 = -16]), so a positional mix-up
         diverges. *)
      closed (sub (big_sub2 (var a) (var b)) (big_sub2 (var b) (var a)))
  | 7 ->
      (* Slot-named prelude binding (round-3 review B1): the forced
         [headList] prelude binding is named [("factor_free", 0)] and
         sits outermost, so the factor pass splits it into the prelude
         set. Under the old name-based slot markers the first free
         variable's slot equaled that literal prelude reference. The
         two occurrences put the prelude reference and the parameter
         in opposite positions ([H (p x)] vs [H (y p)]); conflating
         them feeds [headList] a function. Every bound value is used
         often enough that beta keeps the redexes (single-use would
         inline the differing arguments before factoring and hide the
         conflation): [p] 6x, [x] 2x over a weight-6 list, [y] 4x over
         a weight-2 lambda. [2 * H 7 + 4 * H 1000 = 76 + 16040
         = 16116] on every side. *)
      let p = U.Name ("factor_free", 0) in
      let x = fresh "sx" in
      let y = fresh "sy" in
      let k = fresh "sk" in
      let occ1 = big_add (app (var p) (var x)) in
      let occ2 = big_add (app (var y) (var p)) in
      let inner =
        U.Lambda
          ( x,
            U.Lambda
              ( y,
                add (add occ1 occ1)
                  (add (add occ2 occ2) (add occ2 occ2)) ) )
      in
      app
        (U.Lambda
           ( p,
             app
               (app inner (cons_int (int 7) nil_int))
               (U.Lambda (k, int 1000)) ))
        (force1 U.HeadList)
  | 8 ->
      (* De Bruijn reference across the prelude (round-4 review r2):
         the arm-7 slot-named-prelude shape (two same-shape
         occurrences in opposite positions) plus a [DB(2)] tail
         denoting the prelude [p]. Unfixed factoring inserts the
         helper between [p] and [x] and rebinds the index to the
         helper; the pass must refuse, so every side agrees. [p] is
         used by name throughout (as in arm 7), so dead-binding
         elimination and beta keep the prelude binder: only the
         factor insertion could move the index. The tail list is
         [[8]], not [[7]], so CSE has no duplicate to merge. Closed:
         [2 * H 7 + 4 * H 1000 + head [8] = 16116 + 8 = 16124]. *)
      let p = U.Name ("factor_free", 0) in
      let x = fresh "sx" in
      let y = fresh "sy" in
      let k = fresh "sk" in
      let occ1 = big_add (app (var p) (var x)) in
      let occ2 = big_add (app (var y) (var p)) in
      let inner =
        U.Lambda
          ( x,
            U.Lambda
              ( y,
                add
                  (add (add occ1 occ1)
                     (add (add occ2 occ2) (add occ2 occ2)))
                  (app (U.Var (U.DeBruijn 2))
                     (cons_int (int 8) nil_int)) ) )
      in
      app
        (U.Lambda
           ( p,
             app
               (app inner (cons_int (int 7) nil_int))
               (U.Lambda (k, int 1000)) ))
        (force1 U.HeadList)
  | _ ->
      (* The compiler's chooseData emission shape over different free
         data: one helper, the scrutinee passed as an argument (probes
         5 and 9 become integer Data). *)
      closed
        (add
           (choose7_emission (app (U.Builtin U.IData) (var a)) (int 0))
           (choose7_emission (app (U.Builtin U.IData) (var b)) (int 0)))

let gen_term rng =
  match Random.State.int rng 6 with
  | 4 -> gen_shared rng
  | 0 ->
      (match Random.State.int rng 7 with
      | 6 -> w_strict (pick_int_atom rng)
      | i ->
          let f =
            if Random.State.bool rng then fail_atoms.(Random.State.int rng (Array.length fail_atoms))
            else ok_atoms.(Random.State.int rng (Array.length ok_atoms))
          in
          wrappers.(i) f)
  | 1 -> w_pair_var_branch (U.Lambda (fresh "a", U.Lambda (fresh "b", fail_div_zero)))
  | 2 -> w_var_head (int 0)
  | 3 ->
      (* Case with a lambda branch over a constant scrutinee, in a dead
         branch; plus bare (non-redex) failing atoms to pin verdicts. *)
      let scrut =
        match Random.State.int rng 5 with
        | 0 -> tru
        | 1 -> pair_const
        | 2 -> cons_int (int 0) nil_int
        | 3 -> int 1
        | _ -> unit_const
      in
      let branches =
        match scrut with
        | U.Constant (U.Bool _) -> [ int 1; int 2 ]
        | U.Constant (U.Pair _) -> [ U.Lambda (fresh "a", U.Lambda (fresh "b", fail_div_zero)) ]
        | U.Constant (U.List _) -> [ U.Lambda (fresh "h", U.Lambda (fresh "t", fail_head_empty)); int 0 ]
        | U.Constant (U.Integer _) -> [ int 7; fail_div_zero ]
        | _ -> [ int 7 ]
      in
      let inner = case scrut branches in
      if Random.State.bool rng then w_dead_false inner else inner
  | _ -> (
      (* Round-3 reach arms (review n3): every new rule and every
         near-miss in a discriminating dead-binding wrapper: the
         one-branch and three-branch Bool-builtin cases, a variable
         scrutinee, the known-Bool forced ifThenElse with a failing
         delayed branch, plus firing controls (a known-Bool
         ifThenElse and a two-branch Bool-builtin case).
         The variable scrutinee is bound by an enclosing lambda
         (terms are closed by construction); argument 5 makes the
         case fail at runtime (index out of range), so a rule that
         wrongly calls any of the near-miss shapes total diverges
         from unopt. *)
      match Random.State.int rng 6 with
      | 0 -> w_unused fail_case_bool_1branch
      | 1 -> w_unused fail_case_bool_3branch
      | 2 ->
          let v = fresh "vs" in
          app (U.Lambda (v, w_unused (case (var v) [ int 1; int 2 ]))) (int 5)
      | 3 -> w_unused fail_ite_bad_branch
      | 4 -> w_unused (ite_force (less (int 1) (int 2)) (int 2) (int 3))
      | _ -> w_unused (case_bool_builtin (int 1) (int 2) (int 4) (int 5)))

(* Fixed seeds: every blocking reviewer witness, hand-encoded. *)

(* r1 division witness core: [(lam fun [(lam z (case False 9 z))
   [fun 0]]) (lam n (divide 1 n))] — the var-headed partial application
   inlines into the dead branch only if unknown variables are wrongly
   total heads. *)
let fixed_r1_division =
  let fun_ = fresh "fun" in
  let z = fresh "z" in
  let n = fresh "n" in
  app
    (U.Lambda
       (fun_, app (U.Lambda (z, case fls [ int 9; var z ])) (app (var fun_) (int 0))))
    (U.Lambda (n, divide (int 1) (var n)))

(* r1 force witness core: [(lam z (case False 9 z)) (force v)] with [v]
   free-standing: force of a non-delay. Closed over a constant. *)
let fixed_r1_force = w_dead_false (force (int 3))

(* r2 late_choose7 core: 7-arg chooseData with partial branches. *)
let fixed_r2_choose7 = w_dead_false fail_choose7_partial

(* r2 late_case_list core: list case with a variable branch dividing by
   the head. *)
let fixed_r2_case_list =
  let f = fresh "f" in
  let h = fresh "h" in
  let t = fresh "t" in
  let z = fresh "z" in
  app
    (U.Lambda
       ( f,
         app (U.Lambda (z, case fls [ int 9; var z ]))
           (case (cons_int (int 0) nil_int) [ var f; int 0 ]) ))
    (U.Lambda (h, U.Lambda (t, divide (int 1) (var h))))

(* r2 late_case_data core: case on Data. *)
let fixed_r2_case_data = w_dead_false fail_case_data

(* r2 emission control: the real 7-arg emission stays total and keeps
   its value on every side. *)
let fixed_emission_ok = w_dead_false (choose7_emission (idata 3) (int 99))

(* Lane-34 controls: the newly-total shapes keep their value on every
   side, and the near-miss shapes keep their failures. *)
let fixed_r4_ite_force = w_unused (ite_force (less (int 1) (int 2)) (int 2) (int 3))
let fixed_r4_ite_bad_branch = w_unused fail_ite_bad_branch
(* Round-2 controls: the total-non-Bool-condition near-miss keeps its
   failure in a dead binding (dropped only if total — the round-1
   rule erased it and flipped reject to accept) and in a strict
   position (all sides fail alike). *)
let fixed_r4_ite_add_cond_dead = w_unused fail_ite_add_cond
let fixed_r4_ite_add_cond_strict = w_strict fail_ite_add_cond
let fixed_r4_case_bool = w_unused (case_bool_builtin (int 1) (int 2) (int 4) (int 5))
let fixed_r4_case_bool_1branch = w_unused fail_case_bool_1branch
(* Round-2 shared-subtree witnesses (bare lambdas: the comparator
   probes closures with 5 and 9, and the parameters survive every pass
   as free variables). Swap: [big_add2 5 9 = big_add2 9 5 = 38]: 76.
   Asymmetric: swapping the arguments changes the value
   ([S 5 9 - S 9 5 = -16]), so a positional mix-up diverges. *)
let fixed_shared_swap =
  let a = fresh "sa" in
  let b = fresh "sb" in
  U.Lambda
    (a, U.Lambda (b, add (big_add2 (var a) (var b)) (big_add2 (var b) (var a))))

let fixed_shared_asym =
  let a = fresh "sa" in
  let b = fresh "sb" in
  U.Lambda
    (a, U.Lambda (b, sub (big_sub2 (var a) (var b)) (big_sub2 (var b) (var a))))

let fixed_seeds =
  [
    ("r1-division", fixed_r1_division);
    ("r1-force", fixed_r1_force);
    ("r2-choose7", fixed_r2_choose7);
    ("r2-case-list", fixed_r2_case_list);
    ("r2-case-list-var-head", w_var_head (int 0));
    ("r2-case-data", fixed_r2_case_data);
    ("r2-emission-ok", fixed_emission_ok);
    ("r4-ite-force", fixed_r4_ite_force);
    ("r4-ite-bad-branch", fixed_r4_ite_bad_branch);
    ("r4-ite-add-cond-dead", fixed_r4_ite_add_cond_dead);
    ("r4-ite-add-cond-strict", fixed_r4_ite_add_cond_strict);
    ("r4-case-bool", fixed_r4_case_bool);
    ("r4-case-bool-1branch", fixed_r4_case_bool_1branch);
    ("r8-shared-swap", fixed_shared_swap);
    ("r8-shared-asym", fixed_shared_asym);
  ]

(* [is_total] unit pins for the new rules. *)

let assert_total label term = assert_bool (label ^ ": expected total") (Opt.is_total term)
let assert_nontotal label term = assert_bool (label ^ ": expected non-total") (not (Opt.is_total term))

let test_totality_rules _ =
  assert_total "emission shape" (choose7_emission (idata 3) (int 99));
  assert_nontotal "partial branches" fail_choose7_partial;
  assert_nontotal "constant branches" fail_choose7_const;
  assert_nontotal "case on Data" fail_case_data;
  assert_nontotal "case on String" fail_case_string;
  assert_nontotal "bool false with failing dead branch" (case fls [ int 9; fail_div_zero ]);
  assert_total "bool false both total" (case fls [ int 9; int 10 ]);
  assert_total "bool true" (case tru [ int 1; int 2 ]);
  assert_nontotal "bool true 1-branch" (case tru [ int 1 ]);
  assert_total "int index in range" (case (int 1) [ int 7; int 8 ]);
  assert_nontotal "int index out of range" fail_case_index;
  assert_nontotal "unit 2-branch" (case unit_const [ int 7; int 8 ]);
  assert_total "unit 1-branch" (case unit_const [ int 7 ]);
  assert_total "pair lambda branch"
    (case pair_const
       [
         (let a = fresh "a" in
          let b = fresh "b" in
          U.Lambda (a, U.Lambda (b, add (var a) (var b))));
       ]);
  assert_nontotal "list empty 1-branch" (case nil_int [ list_head_value ]);
  (* Only constants have a visible kind: a mkCons application is
     KUnknown even though it builds a non-empty list. *)
  assert_nontotal "list application scrutinee" (case (cons_int (int 1) nil_int) [ list_head_value; int 0 ]);
  assert_total "list nonempty"
    (case
       (U.Constant (U.List (U.TyInteger, [ U.Integer Z.one ])))
       [
         (let h = fresh "h" in
          let t = fresh "t" in
          U.Lambda (h, U.Lambda (t, var h)));
         int 0;
       ]);
  (* Rule (a) (round 2): force of a saturated forced-ifThenElse
     whose condition is total AND known Bool by shape (a Bool
     constant, or a saturated bool-returning-builtin application)
     with Delays of total terms is total. Round 1 also accepted any
     total condition; that erased failing non-bool conditions, so the
     pins below lock the restriction. *)
  assert_total "forced ifThenElse, comparison cond"
    (ite_force (less (int 1) (int 2)) (int 2) (int 3));
  assert_total "forced ifThenElse, Bool constant cond"
    (ite_force tru (int 2) (int 3));
  assert_total "forced ifThenElse, nullList cond"
    (ite_force (app (force1 U.NullList) nil_int) (int 2) (int 3));
  assert_nontotal "forced ifThenElse, Var cond"
    (ite_force (var (fresh "c")) (int 2) (int 3));
  assert_nontotal "forced ifThenElse, integer constant cond" fail_ite_int_cond;
  assert_nontotal "forced ifThenElse, total non-Bool sum cond" fail_ite_add_cond;
  assert_nontotal "forced ifThenElse, total non-Bool builtin cond" fail_ite_len_cond;
  assert_nontotal "forced ifThenElse, failing delayed branch" fail_ite_bad_branch;
  assert_nontotal "forced ifThenElse, failing condition" fail_ite_bad_cond;
  assert_nontotal "forced ifThenElse, non-Delay branch" fail_ite_nondelay_branch;
  assert_nontotal "force of variable" (force (var (fresh "v")));
  (* Rule (b'): case on a saturated Bool-returning builtin with two
     total branches is total. *)
  assert_total "case on lessThanInteger, two total branches"
    (case_bool_builtin (int 1) (int 2) (int 4) (int 5));
  assert_total "case on nullList, two total branches"
    (case (app (force1 U.NullList) nil_int) [ int 4; int 5 ]);
  (* Lane 34 round 5 (lane-36 landing guard, front-end independent):
     ill-typed builtin arguments stay classed total — the
     well-typed-argument precondition. [equalsInteger] on a
     bytestring and an integer (the reviewer's `equalsInteger #78 1`;
     [bs "x"] is the byte 0x78) and [nullList] on an integer (the
     reviewer's `nullList 1`) are saturated Bool-returning builtins,
     so rules (a)/(b') treat them exactly like well-typed
     conditions/scrutinees. This pins the optimizer-side soundness
     boundary: it holds only because the front end (CBL-66/CBL-67)
     can no longer emit such terms. *)
  assert_total "forced ifThenElse, ill-typed equalsInteger cond"
    (ite_force
       (app (app (U.Builtin U.EqualsInteger) (bs "x")) (int 1))
       (int 2) (int 3));
  assert_total "case on ill-typed nullList scrutinee, two total branches"
    (case (app (force1 U.NullList) (int 1)) [ int 4; int 5 ]);
  assert_nontotal "case on Bool builtin, one branch" fail_case_bool_1branch;
  assert_nontotal "case on Bool builtin, three branches" fail_case_bool_3branch;
  assert_nontotal "case on Bool builtin, failing branch" fail_case_bool_badtail;
  assert_nontotal "case on non-Bool builtin" fail_case_nonbool_scrut;
  assert_nontotal "case on partial Bool builtin" fail_case_bool_partial;
  assert_nontotal "case on variable scrutinee" (case (var (fresh "v")) [ int 1; int 2 ]);
  assert_bool "cse agrees with optimize" (Cabol_uplc.Cse.is_total fail_case_data = Opt.is_total fail_case_data)

(* Outcome comparison. *)

let mk_program term = U.mk_program ~version:(1, 1, 0) term

type outcome_class = Success of string | Failure | Unsupported

let show_value = function
  | E.VConst c -> Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_constant c
  | E.VValue policies ->
      let tokens xs = U.Map (List.map (fun (k, q) -> U.B k, U.I q) xs) in
      let data = U.Map (List.map (fun (p, xs) -> U.B p, tokens xs) policies) in
      Format.asprintf "Value %a" Cabol_uplc.Uplc_pp.pp_constant (U.Data data)
  | E.VClosure _ -> "<closure>"
  | E.VBuiltin _ -> "<builtin>"
  | E.VDelay _ -> "<delay>"
  | E.VConstr (tag, fs) -> Printf.sprintf "<constr %d/%d>" tag (List.length fs)
  | E.VBlsG1 _ -> "<bls12_381_G1_element>"
  | E.VBlsG2 _ -> "<bls12_381_G2_element>"
  | E.VBlsMl _ -> "<bls12_381_MlResult>"

(* A higher-order result is observed, not named. The initial outcome
   (Failure / Unsupported / Success) is kept as is; a successful closure
   or builtin result is then applied to each probe argument and a delay
   is forced, and those outcomes are appended to the Success payload,
   recursively up to [observe_depth] steps. So an immediate failure
   never equals a function that fails only when applied, and two sides
   returning different functions compare unequal (round-3 review: a
   fixed "<closure>" name let a corrupted closure body pass; round-4
   review: replacing the initial outcome by the observation equated
   "fails now" with "returns (lam _ error)"). Every side gets the same
   probes, so the comparison stays one-input-per-term. *)
let observe_depth = 3
let probe_ints = [ 5; 9 ]

let rec observe depth term =
  match E.run (mk_program term) with
  | E.Success ((E.VConst _ | E.VValue _) as v) -> show_value v
  | E.Success ((E.VClosure _ | E.VBuiltin _) as v) ->
      if depth = 0 then show_value v
      else
        show_value v ^ "{"
        ^ String.concat ";"
            (List.map
               (fun n -> string_of_int n ^ "->" ^ observe (depth - 1) (U.Apply (term, int n)))
               probe_ints)
        ^ "}"
  | E.Success (E.VDelay _ as v) ->
      if depth = 0 then show_value v
      else show_value v ^ "{force->" ^ observe (depth - 1) (U.Force term) ^ "}"
  | E.Success ((E.VConstr _ | E.VBlsG1 _ | E.VBlsG2 _ | E.VBlsMl _) as v) ->
      show_value v
  | E.Failure _ -> "Failure"
  | E.Unsupported _ -> "Unsupported"

let classify term =
  match E.run (mk_program term) with
  | E.Success _ -> Success (observe observe_depth term)
  | E.Failure _ -> Failure
  | E.Unsupported _ -> Unsupported

let show_class = function
  | Success v -> "Success(" ^ v ^ ")"
  | Failure -> "Failure"
  | Unsupported -> "Unsupported"

let o1 term = Opt.optimize_at_level O.O1 term
let o3 term = Opt.optimize_at_level O.O3 term

(* The beta2-disabled side runs in a forked child (like the shrink and
   choosedata differentials): the child sets [CABOL_DEBUG_UPLC_DISABLE]
   in its own environment and marshals its O3 output back, so this
   process's environment — which OUnit requires to stay unchanged — is
   never touched. *)
let o3_no_beta2 term =
  let rd, wr = Unix.pipe () in
  match Unix.fork () with
  | 0 ->
      Unix.close rd;
      Unix.putenv "CABOL_DEBUG_UPLC_DISABLE" "beta2";
      let channel = Unix.out_channel_of_descr wr in
      (try Marshal.to_channel channel (o3 term) [] with _ -> ());
      close_out channel;
      Unix._exit 0
  | pid ->
      Unix.close wr;
      let channel = Unix.in_channel_of_descr rd in
      let out : U.term = Marshal.from_channel channel in
      close_in channel;
      let _, _ = Unix.waitpid [] pid in
      out
  | exception _ -> assert_failure "no-beta2 control: fork failed"

let check_term ~label term =
  let sides =
    [ ("unopt", term); ("o1", o1 term); ("o3", o3 term); ("o3-no-beta2", o3_no_beta2 term) ]
  in
  let outcomes = List.map (fun (name, t) -> (name, classify t)) sides in
  let _, first = List.hd outcomes in
  List.iter
    (fun (name, outcome) ->
      assert_equal ~msg:(Printf.sprintf "%s: %s vs unopt" label name) ~printer:show_class first outcome)
    (List.tl outcomes)

(* Self-test of the comparator: results that differ only inside a
   closure body or a delayed computation, or only in WHEN they fail,
   must classify differently. *)
let test_comparator_observes_functions _ =
  let x = fresh "x" in
  let y = fresh "y" in
  let w = fresh "w" in
  let id = U.Lambda (x, var x) in
  assert_bool "closure bodies differ (identity vs 777)" (classify id <> classify (U.Lambda (y, int 777)));
  assert_bool "identity vs constant 5 (second probe 9)" (classify id <> classify (U.Lambda (w, int 5)));
  assert_bool "delay 1 vs delay error"
    (classify (U.Delay (int 1)) <> classify (U.Delay U.Error));
  let b = fresh "broken" in
  assert_bool "immediate failure vs closure that fails when applied"
    (classify fail_div_zero <> classify (U.Lambda (b, U.Error)));
  let d = fresh "d" in
  let seed63 = app (U.Lambda (d, U.Force (var d))) (U.Delay (let z = fresh "z" in U.Lambda (z, var z))) in
  assert_equal ~printer:show_class
    (Success "<closure>{5->(con integer 5);9->(con integer 9)}") (classify seed63)

let test_fixed_seeds _ = List.iter (fun (name, term) -> check_term ~label:("fixed " ^ name) term) fixed_seeds

let test_generated _ =
  let log_lines = ref [] in
  let emit line = log_lines := line :: !log_lines in
  let divergences = ref [] in
  for i = 0 to seeds - 1 do
    let seed = seed_start + i in
    let rng = Random.State.make [| seed; 0x9E3779B9 |] in
    let term = gen_term rng in
    let sides =
      [ ("unopt", term); ("o1", o1 term); ("o3", o3 term); ("o3-no-beta2", o3_no_beta2 term) ]
    in
    let outcomes = List.map (fun (name, t) -> (name, classify t)) sides in
    let _, first = List.hd outcomes in
    if List.exists (fun (_, outcome) -> outcome <> first) (List.tl outcomes) then (
      divergences := seed :: !divergences;
      emit
        (Printf.sprintf "seed %d: %s" seed
           (String.concat " " (List.map (fun (name, outcome) -> name ^ "=" ^ show_class outcome) outcomes)));
      (try
         emit
           (Printf.sprintf "seed %d term: %s" seed
              (Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_program (U.mk_program ~version:(1, 1, 0) term)))
       with _ -> ()))
  done;
  let summary =
    Printf.sprintf "seeds=%d start=%d divergences=%d" seeds seed_start (List.length !divergences)
  in
  emit summary;
  (match log_path with
  | Some path ->
      let channel = open_out path in
      List.iter (fun line -> output_string channel (line ^ "\n")) (List.rev !log_lines);
      close_out channel
  | None -> ());
  print_string (summary ^ "\n");
  flush stdout;
  assert_bool
    (Printf.sprintf "optimizer divergences at seeds: %s" (String.concat "," (List.map string_of_int (List.rev !divergences))))
    (!divergences = [])

let suite =
  "o3 optimizer differential"
  >::: [
         "totality rules (chooseData 7-arg, Case table)" >:: test_totality_rules;
         "comparator observes closures and delays" >:: test_comparator_observes_functions;
         "fixed reviewer witnesses agree" >:: test_fixed_seeds;
         "generated terms agree on unopt/O1/O3/O3-no-beta2" >:: test_generated;
       ]

let () = run_test_tt_main suite