open OUnit2
open Cabol_cps
open Cps_ast

module O = Cabol_common.Optimization_level

(* Bounded shrink differential (default-O3 lane round 2, item 3): generate
   small well-formed CPS terms that deliberately reuse continuation and
   term names across definition/rest, inner/outer scopes, and argument
   positions; compile each through [Compile.compile_from_cps] at O3 with
   shrink enabled and with shrink disabled (dynamic [CABOL_DEBUG_CPS_DISABLE]
   gate); evaluate both on fixed inputs with the reference evaluator and
   require equal outcomes (compile success and accept/reject).

   Call-site arguments ([TContApp]/[TApp]/[TPrimApp] positions) sometimes
   carry free continuation names of in-scope continuations, in the three
   F1-R2 regression shapes from test_located_cps.ml: (a) a [TPrimApp]
   argument whose result continuation is in scope; (b) the
   lambda-argument form whose body calls an in-scope continuation;
   (c) multi-parameter calls (up to three parameters) where any one
   position — not only the first — may be the carrying one. The summary
   line therefore also reports the F1-R2 power survey: [contarg_terms]
   (valid terms with a continuation-name-carrying argument),
   [rule2b_sites] (rule-2B inline sites seeing such an argument), and
   [f1r2_declined] (sites where the F1-R2 guard,
   [Optimize.args_conts_safe_in_body] as mirrored by
   [arg_cont_captured_here], declines the inline), plus
   [totality_declined] (structural rule-2B sites where the rule-2B
   totality guard — [Optimize.cps_may_fail] as mirrored by
   [may_fail_here], with the strict-halt-use exception — declines the
   inline; seed 860 made this guard necessary).

   Shrinkdiff-r3 adds two generator classes: (d) computed-head
   applications whose head can be a failing lambda (finding 1), and
   (e) non-tail [THalt] let-RHS / let-bound jumps to halting
   continuations (finding 2). Two fixed witnesses ([witness_computed_head],
   [witness_non_tail_halt]) run with every configuration so the bounded
   default run detects the power mutations: M3 (rule-2B totality guard
   off), M4 (finding-1 fix reverted: computed heads total again), M5
   (finding-2 fix reverted: rule-2C truncation back).

   Shrinkdiff-r4 adds one generator class: (f) a let-bound lambda whose
   body calls an in-scope continuation, with its single use under an
   inner [TLetCont] that rebinds that continuation name (round-2 review
   finding R2). Fixed witness [witness_shadowed_cont] runs with every
   configuration so the bounded default run detects M6 (finding-R2 fix
   reverted: rule-2D continuation-capture check removed). It agrees
   on/off at HEAD (both sides accept); M6 moves the lambda below the
   rebinding and rejects.

   Seeded and reproducible. [SHRINK_DIFF_SEEDS]/[SHRINK_DIFF_START] resize
   the run (suite default 200; the lane ran 5,000 in scratch).
   [SHRINK_DIFF_LOG] names a file receiving counts and every divergence
   (each with its input term and shrunk CPS).
   [SHRINK_DIFF_DUMP] names a directory receiving the first 50 valid terms'
   on/off UPLC pairs plus a manifest for pluc confirmation. *)

let seeds =
  match Sys.getenv_opt "SHRINK_DIFF_SEEDS" with
  | Some s -> (try int_of_string s with Failure _ -> 200)
  | None -> 200

let seed_start =
  match Sys.getenv_opt "SHRINK_DIFF_START" with
  | Some s -> (try int_of_string s with Failure _ -> 0)
  | None -> 0

let dump_dir = Sys.getenv_opt "SHRINK_DIFF_DUMP"
let log_path = Sys.getenv_opt "SHRINK_DIFF_LOG"

let cont_pool = [| "k"; "h" |]
let var_pool = [| "x"; "y"; "p"; "z" |]
let max_depth = 5
let dump_count = 50

(* Term variables in scope, plus continuations in scope with the arity of
   their visible binding (innermost first, so shadowing resolves). *)
type env = { vars : string list; conts : (string * int) list }

let pick_list rng l = List.nth l (Random.State.int rng (List.length l))
let pick_array rng a = a.(Random.State.int rng (Array.length a))

(* Innermost arity for a continuation name. *)
let lookup_arity env name = List.assoc name env.conts

let distinct_names env =
  List.sort_uniq String.compare (List.map fst env.conts)

let pick_cont rng env =
  let name = pick_list rng (distinct_names env) in
  (name, lookup_arity env name)

let arity1_conts env =
  List.filter_map
    (fun name -> match lookup_arity env name with 1 -> Some name | _ -> None)
    (distinct_names env)

let gen_value rng env =
  match Random.State.int rng 10 with
  | 0 -> TValue (VInt (Random.State.int rng 4))
  | 1 -> TValue (VBool (Random.State.bool rng))
  | 2 -> TValue VUnit
  | _ -> TVar (pick_list rng env.vars)

let gen_params rng =
  (* Up to three parameters, mirroring the three-parameter F1-R2 regression
     (f1r2_arg_capture3_input): multi-parameter continuations let a
     continuation-name-carrying argument sit in a non-first position. *)
  let n = 1 + Random.State.int rng 3 in
  let rec loop acc =
    if List.length acc >= n then acc
    else
      let v = pick_array rng var_pool in
      if List.mem v acc then loop acc else loop (v :: acc)
  in
  loop []

(* Lambda-argument form whose body calls an in-scope continuation (shape
   (b) of the F1-R2 regressions: the argument as a whole then carries a
   free continuation name). Flat — a primapp or jump over plain values —
   so it never grows the term and always terminates. The arity-1 branch
   covers [TPrimApp]'s single-result continuation; otherwise the body
   jumps to an in-scope continuation of any arity with the right number
   of plain-value arguments. *)
let gen_lambda_forced rng env =
  let p = pick_array rng var_pool in
  let body_env = { env with vars = p :: env.vars } in
  let v () = gen_value rng body_env in
  let body =
    match arity1_conts env with
    | _ :: _ ->
        let c = pick_list rng (arity1_conts env) in
        TPrimApp (PChooseUnit, [ v (); v () ], c)
    | [] ->
        let c, n = pick_cont rng env in
        TContApp (c, List.init n (fun _ -> v ()))
  in
  TApp (TValue (VBuiltin "lambda"), [ TVar p; body ])

let rec gen_term rng depth env =
  if depth <= 0 then gen_leaf rng env
  else
    match Random.State.int rng 11 with
    | 0 ->
        let x = pick_array rng var_pool in
        TLet
          ( x,
            gen_value rng env,
            gen_term rng (depth - 1) { env with vars = x :: env.vars } )
    | 1 | 2 ->
        (* Same small name pools guarantee shadowing across scopes. The
           definition sees the outer continuation scope (nonrecursive);
           only the rest sees the new binding. Parameters scope over the
           definition only. *)
        let c = pick_array rng cont_pool in
        let params = gen_params rng in
        let defn =
          gen_term rng (depth - 1)
            { vars = params @ env.vars; conts = env.conts }
        in
        let rest =
          gen_term rng (depth - 1)
            { env with conts = (c, List.length params) :: env.conts }
        in
        TLetCont (c, params, defn, rest)
    | 3 ->
        let c, n = pick_cont rng env in
        TContApp (c, List.init n (fun _ -> gen_arg rng env depth))
    | 4 -> (
        match arity1_conts env with
        | [] -> gen_leaf rng env
        | names ->
            let c = pick_list rng names in
            let op, args =
              if Random.State.bool rng then
                (PChooseUnit, [ gen_arg rng env depth; gen_arg rng env depth ])
              else (PAdd, [ gen_arg rng env depth; gen_arg rng env depth ])
            in
            TPrimApp (op, args, c))
    | 5 ->
        TIf
          ( gen_value rng env,
            gen_term rng (depth - 1) env,
            gen_term rng (depth - 1) env )
    | 6 ->
        (* Immediately-applied lambda value. *)
        let p = pick_array rng var_pool in
        TApp
          ( TValue (VBuiltin "lambda"),
            [ TVar p; gen_term rng (depth - 1) { env with vars = p :: env.vars } ]
          )
    | 7 ->
        (* General application with a computed function child (never a
           bare variable, so no fix-combinator loop can hang evaluation).
           The function child may itself be a jump, mirroring the F3
           probe shapes. *)
        TApp (gen_term rng (depth - 1) env, [ gen_arg rng env depth ])
    | 8 ->
        (* Computed-head application whose head can be a failing lambda
           (shrinkdiff-r3 finding 1): the head selects between two lambda
           values over the program parameter, so the call itself can fail
           before any jump. Bodies stay flat (error, halt of a value, or
           the parameter) so the term always terminates. *)
        let p = pick_array rng var_pool in
        let lam_body () =
          match Random.State.int rng 3 with
          | 0 -> TError "gen-computed-head"
          | 1 -> THalt (gen_value rng env)
          | _ -> TVar p
        in
        let lam () =
          TApp (TValue (VBuiltin "lambda"), [ TVar p; lam_body () ])
        in
        TApp
          ( TIf (gen_value rng env, lam (), lam ()),
            [ gen_arg rng env depth ] )
    | 9 -> (
        (* Non-tail halt (shrinkdiff-r3 finding 2): a let whose RHS halts
           while its rest still runs, so rule 2C must decline; or the
           same shape with a let-bound jump to an in-scope continuation.
           No fix-combinator loop can hang evaluation: halted values are
           flat and jumps target in-scope continuations. *)
        match Random.State.bool rng with
        | true ->
            let x = pick_array rng var_pool in
            TLet
              ( x,
                THalt (gen_value rng env),
                gen_term rng (depth - 1) { env with vars = x :: env.vars } )
        | false -> (
            match env.conts with
            | [] -> gen_leaf rng env
            | _ ->
                let c, n = pick_cont rng env in
                let v () = gen_value rng env in
                let x = pick_array rng var_pool in
                TLet
                  ( x,
                    TContApp (c, List.init n (fun _ -> v ())),
                    gen_term rng (depth - 1) { env with vars = x :: env.vars } )
            ))
    | 10 -> (
        (* Shadowed continuation capture (shrinkdiff-r4 finding R2): a
           let-bound lambda whose body calls an in-scope continuation,
           with its single use under an inner [TLetCont] that rebinds
           that continuation name. Rule 2D must decline the move; the
           use is a single [TApp] so the site always fires
           structurally. Bodies stay flat so the term terminates. *)
        match arity1_conts env with
        | [] -> gen_leaf rng env
        | names ->
            let h = pick_list rng names in
            let x = pick_array rng var_pool in
            let p = pick_array rng var_pool in
            let q = pick_array rng var_pool in
            let v () = gen_value rng env in
            let lam =
              TApp
                ( TValue (VBuiltin "lambda"),
                  [ TVar p; TPrimApp (PChooseUnit, [ v (); v () ], h) ] )
            in
            TLet
              ( x, lam,
                TLetCont
                  ( h, [ q ],
                    gen_term rng (depth - 1) env,
                    TApp (TVar x, [ TValue VUnit ]) ) ))
    | _ -> gen_leaf rng env

and gen_leaf rng env =
  let v = gen_value rng env in
  if env.conts = [] then
    if Random.State.bool rng then THalt v else TError "gen-leaf"
  else
    match Random.State.int rng 4 with
    | 0 -> THalt v
    | 1 -> TError "gen-leaf"
    | 2 ->
        let c, n = pick_cont rng env in
        TContApp (c, List.init n (fun _ -> gen_arg rng env 0))
    | _ -> (
        match arity1_conts env with
        | [] -> THalt v
        | names ->
            TPrimApp
              (PChooseUnit, [ gen_arg rng env 0; gen_arg rng env 0 ],
               pick_list rng names))

(* A call-site argument ([TContApp]/[TApp]/[TPrimApp] positions, never a
   condition or halted value). Usually a plain value, but sometimes one
   of the F1-R2 shapes so the argument carries a free continuation name
   of an in-scope continuation while continuation-name reuse across
   scopes (the shared [cont_pool]) still lets a continuation body rebind
   it at the substitution site:

   (a) a [TPrimApp] argument whose result continuation is in scope
       (the f1r2_arg_capture_input shape; in a multi-parameter call any
       position — not only the first — may carry it, cf. (c));
   (b) the lambda-argument form whose body calls an in-scope
       continuation (the f1r2_arg_capture_lambda_input shape);
   (c) falls out of (a)/(b): every argument position is drawn
       independently, so in a multi-parameter call any one of them may
       be the continuation-name-carrying one.

   Every name comes from [env], so generated arguments only ever mention
   bound variables and continuations and pass the validity check. *)
and gen_arg rng env depth =
  match Random.State.int rng 10 with
  | 0 | 1 -> (
      match arity1_conts env with
      | [] -> gen_value rng env
      | names ->
          let c = pick_list rng names in
          let op, args =
            if Random.State.bool rng then
              (PChooseUnit, [ gen_value rng env; gen_value rng env ])
            else (PAdd, [ gen_value rng env; gen_value rng env ])
          in
          TPrimApp (op, args, c))
  | 2 when env.conts <> [] -> gen_lambda_forced rng env
  | 3 when env.conts <> [] && depth > 0 ->
      let p = pick_array rng var_pool in
      TApp
        ( TValue (VBuiltin "lambda"),
          [ TVar p; gen_term rng (depth - 1) { env with vars = p :: env.vars } ]
        )
  | _ -> gen_value rng env

let gen_body seed =
  let rng = Random.State.make [| seed; 0x9E3779B9 |] in
  (* The wrapper binds two live identity continuations so generated uses
     always have an outer binding to resolve against (and to shadow). *)
  let env = { vars = [ "ctx" ]; conts = [ ("h", 1); ("k", 1) ] } in
  let inner = gen_term rng max_depth env in
  TLetCont
    ("k", [ "x" ], TVar "x", TLetCont ("h", [ "y" ], TVar "y", inner))

(* Fixed witnesses (shrinkdiff-r3): the generator reaches both new
   classes, but only by chance per seed. These two bodies guarantee the
   BOUNDED DEFAULT run (seeds 0..199) exercises them, so it detects the
   M3/M4/M5 power mutations below. Both agree on/off at HEAD (both
   sides reject); each diverges under its mutation:
   - [witness_computed_head]: a rule-2B site whose argument is a
     computed-head failing application (finding 1). The fixed guard
     declines; M3 (totality guard off) and M4 (finding-1 fix reverted:
     computed heads total again) inline it and accept.
   - [witness_non_tail_halt]: a let-bound jump to a halting continuation
     whose rest fails (finding 2). The fixed rule 2C declines after the
     sound halt-exception inline; M5 (finding-2 fix reverted: 2C
     truncation back) truncates the rest and accepts. *)
(* Same shape as the [r1_computed_head_failing_app_input] regression in
   test_located_cps.ml (the reviewer's guard probe): a deliberately
   "thinner" witness — a bare [THalt (VInt 0)] continuation body — is
   already erased on both sides by the pre-existing UPLC optimizer, so
   it cannot witness a CPS-shrink divergence. This shape survives to
   the CPS-shrink comparison on the off side (it rejects there). *)
let witness_computed_head =
  let unit = TValue VUnit in
  let lam p body = TApp (TValue (VBuiltin "lambda"), [ TVar p; body ]) in
  let computed = TApp (TIf (TVar "ctx", TVar "f", TVar "f"), [ unit ]) in
  let guarded =
    TLetCont
      ( "after", [ "z" ],
        TIf (TVar "ctx", THalt (TVar "p"), THalt (TValue (VInt 0))),
        TPrimApp (PUnIData, [ TIf (TVar "ctx", TVar "p", TVar "d") ], "after") )
  in
  TLetCont
    ( "k", [ "x" ], TVar "x",
      TLetCont
        ( "h", [ "y" ], TVar "y",
          TLetCont
            ( "data", [ "d" ],
              TLet
                ( "f", lam "u" (TError "w-computed"),
                  TLetCont ("wk", [ "p" ], guarded, TContApp ("wk", [ computed ])) ),
              TPrimApp (PIData, [ TValue (VInt 0) ], "data") ) ) )

let witness_non_tail_halt =
  TLetCont
    ( "k", [ "x" ], TVar "x",
      TLetCont
        ( "h", [ "y" ], TVar "y",
          TLetCont
            ( "wk", [ "p" ], THalt (TVar "p"),
              TLet
                ( "ignored",
                  TContApp ("wk", [ TValue (VInt 1) ]),
                  TError "w-halt" ) ) ) )

(* Fixed witness (shrinkdiff-r4): a rule-2D site whose let-bound lambda
   calls the outer [h] while its single use sits under an inner
   [TLetCont] rebinding [h] to an error. Same shape as the
   [r2_capture_input] regression in test_located_cps.ml (the reviewer's
   capture probe), wrapped in the live outer continuations. The fixed
   guard declines the move, so both sides call the outer identity [h]
   and accept; M6 (rule-2D capture check removed) moves the lambda
   below the rebinding and every input rejects. *)
let witness_shadowed_cont =
  let unit = TValue VUnit in
  let lam p body = TApp (TValue (VBuiltin "lambda"), [ TVar p; body ]) in
  TLetCont
    ( "k", [ "x" ], TVar "x",
      TLetCont
        ( "h", [ "y" ], TVar "y",
          TLet
            ( "f", lam "u" (TPrimApp (PChooseUnit, [ unit; unit ], "h")),
              TLetCont ("h", [ "q" ], TError "w-shadowed-inner",
                TApp (TVar "f", [ unit ])) ) ) )

module CSet = Set.Make (String)

(* Free continuation names of [term] relative to [bound]. Mirrors
   [Cps_validator.free_conts], except [TLetCont] scope is precise
   (nonrecursive: its name binds in its rest only, not its definition —
   matching the generator and the optimizer's use counters). Generated
   arguments never use their own binder in definition position, so the
   two walks agree on every generated argument. *)
let rec free_conts_of_term bound = function
  | TLocated (_, t) -> free_conts_of_term bound t
  | TValue _ | TVar _ | TError _ -> CSet.empty
  | TLet (_, e1, e2) ->
      CSet.union (free_conts_of_term bound e1) (free_conts_of_term bound e2)
  | TLetCont (k, _, defn, rest) ->
      CSet.union
        (free_conts_of_term bound defn)
        (free_conts_of_term (CSet.add k bound) rest)
  | TApp (f, args) ->
      List.fold_left
        (fun acc t -> CSet.union acc (free_conts_of_term bound t))
        (free_conts_of_term bound f) args
  | TContApp (k, args) ->
      let here = if CSet.mem k bound then CSet.empty else CSet.singleton k in
      List.fold_left
        (fun acc t -> CSet.union acc (free_conts_of_term bound t))
        here args
  | TPrimApp (_, args, k) ->
      let here = if CSet.mem k bound then CSet.empty else CSet.singleton k in
      List.fold_left
        (fun acc t -> CSet.union acc (free_conts_of_term bound t))
        here args
  | TIf (c, t, e) ->
      CSet.union (free_conts_of_term bound c)
        (CSet.union (free_conts_of_term bound t) (free_conts_of_term bound e))
  | TSelect (r, _) -> free_conts_of_term bound r
  | TConstr (_, fields) ->
      List.fold_left
        (fun acc t -> CSet.union acc (free_conts_of_term bound t))
        CSet.empty fields
  | TCase (s, branches) ->
      List.fold_left
        (fun acc t -> CSet.union acc (free_conts_of_term bound t))
        (free_conts_of_term bound s) branches
  | THalt t -> free_conts_of_term bound t

(* Does [arg] carry a free continuation name — i.e. would the name
   resolve to an enclosing binding once the argument is placed at a call
   site? Internal [TLetCont] binders are accounted for by the walk. *)
let arg_carries_cont arg =
  not (CSet.is_empty (free_conts_of_term CSet.empty arg))

(* Test-only mirror of [Optimize.arg_cont_captured_in_body]
   (src/cps/optimize.ml): a free continuation name of [arg] is captured
   when [arg] is substituted for [param] in [cont_body] and a free
   occurrence of [param] sits under a [TLetCont] binder naming that
   continuation. Kept in sync with the optimizer by hand; src/ is frozen
   for this lane, so the survey cannot call it directly. *)
let arg_cont_captured_here param arg cont_body =
  let fc = free_conts_of_term CSet.empty arg in
  if CSet.is_empty fc then false
  else
    let rec walk under shadowed = function
      | TLocated (_, t) -> walk under shadowed t
      | TVar y -> y = param && (not shadowed) && under
      | TValue _ | TError _ -> false
      | TLet (y, t1, t2) ->
          walk under shadowed t1
          || walk under (shadowed || y = param) t2
      | TLetCont (h, params, defn, rest) ->
          walk under (shadowed || List.mem param params) defn
          || walk (under || CSet.mem h fc) shadowed rest
      | TApp (f, args) -> (
          match (f, args) with
          | TValue (VBuiltin "lambda"), [ TVar p; body ] ->
              p <> param && walk under shadowed body
          | _ ->
              walk under shadowed f || List.exists (walk under shadowed) args)
      | TContApp (_, args) -> List.exists (walk under shadowed) args
      | TPrimApp (_, args, _) -> List.exists (walk under shadowed) args
      | TIf (c, tt, e) ->
          walk under shadowed c || walk under shadowed tt
          || walk under shadowed e
      | TSelect (record, _) -> walk under shadowed record
      | TConstr (_, fields) -> List.exists (walk under shadowed) fields
      | TCase (s, branches) ->
          walk under shadowed s
          || List.exists (walk under shadowed) branches
      | THalt tt -> walk under shadowed tt
    in
    walk false false cont_body

let rec strip_locs = function TLocated (_, t) -> strip_locs t | t -> t

(* Test-only mirror of [Optimize.cps_may_fail] (src/cps/optimize.ml):
   conservative "cannot be safely dropped" analysis. Kept in sync by
   hand; the survey counts declines by the rule-2B totality guard.
   Mirrors the finding-1 shape exactly on raw (location-free) terms:
   lambda-value formation is total; a beta-redex of a syntactic lambda
   value applied to its single parameter is total iff the body and the
   argument are; every other head counts as may-fail. *)
let rec may_fail_here = function
  | TLocated (_, t) -> may_fail_here t
  | TError _ | THalt _ -> true
  | TContApp _ | TPrimApp _ -> true
  | TSelect _ -> true
  | TApp (f, args) -> (
      match (strip_locs f, args) with
      | TValue (VBuiltin "lambda"), [ p; _ ] -> (
          match strip_locs p with TVar _ -> false | _ -> true)
      | _ -> (
          match strip_locs f with
          | TApp (g, gargs) -> (
              match (strip_locs g, gargs) with
              | TValue (VBuiltin "lambda"), [ p; body ] -> (
                  match strip_locs p with
                  | TVar _ when List.length args = 1 ->
                      may_fail_here body || List.exists may_fail_here args
                  | _ -> true)
              | _ -> true)
          | _ -> true))
  | TLet (_, t1, t2) | TLetCont (_, _, t1, t2) ->
      may_fail_here t1 || may_fail_here t2
  | TIf (c, t, e) ->
      may_fail_here c || may_fail_here t || may_fail_here e
  | TConstr (_, fields) -> List.exists may_fail_here fields
  | TCase (s, branches) ->
      may_fail_here s || List.exists may_fail_here branches
  | TValue _ | TVar _ -> false

(* Test-only mirror of the rule-2B totality exception
   ([Optimize.args_total_or_strict_halt_use]): a failing argument whose
   parameter occurs exactly once, as the halted value itself. *)
let is_halt_var_use_here param cont_body =
  match strip_locs cont_body with
  | THalt halted -> (
      match strip_locs halted with TVar q -> q = param | _ -> false)
  | _ -> false

(* F1-R2 survey over one valid body. Counts: whether any call-site
   argument ([TContApp]/[TPrimApp]/value-position [TApp] arguments; the
   lambda-constructor [TApp (VBuiltin "lambda", [TVar p; body])] is a
   binder plus body rather than a call, so its body is recursed into but
   not counted as an argument) carries a free continuation name; how many
   rule-2B sites (single [TContApp] use, no [TPrimApp] uses, matching
   arity, non-identity body — the structural preconditions of rule 2B in
   [shrink_term]) see such an argument; at how many of those the
   F1-R2 guard would decline the inline; and at how many structural
   rule-2B sites (whether or not they see a carrying argument) the
   rule-2B totality guard ([cps_may_fail], mirrored by [may_fail_here])
   declines the inline. *)
let survey_body body =
  let has_carrying_arg = ref false in
  let sites = ref 0 in
  let declined = ref 0 in
  let totality_declined = ref 0 in
  let note_arg a = if arg_carries_cont a then has_carrying_arg := true in
  let rec walk term =
    match term with
    | TContApp (_, args) ->
        List.iter (fun a -> note_arg a; walk a) args
    | TPrimApp (_, args, _) ->
        List.iter (fun a -> note_arg a; walk a) args
    | TApp (f, args) -> (
        match (f, args) with
        | TValue (VBuiltin "lambda"), [ TVar _; body ] -> walk body
        | _ ->
            walk f;
            List.iter (fun a -> note_arg a; walk a) args)
    | TLetCont (k, params, cont_body, rest) ->
        walk cont_body;
        walk rest;
        let is_identity =
          match cont_body with
          | TVar y -> (match params with [ x ] -> x = y | _ -> false)
          | _ -> false
        in
        if
          (not is_identity)
          && Optimize.count_contapp_uses k rest = 1
          && Optimize.count_primapp_uses k rest = 0
        then (
          match Optimize.find_contapp_args k rest with
          | Some args when List.length args = List.length params ->
              (* Rule-2B totality-guard reach over every structural site:
                 the guard declines unless each failing argument is total
                 or is the single halted value itself. *)
              if
                not
                  (List.for_all2
                     (fun param arg ->
                       (not (may_fail_here arg))
                       || (Optimize.count_occurrences param cont_body = 1
                          && is_halt_var_use_here param cont_body))
                     params args)
              then incr totality_declined;
              if List.exists arg_carries_cont args then (
                incr sites;
                if
                  not
                    (List.for_all2
                       (fun param arg ->
                         not (arg_cont_captured_here param arg cont_body))
                       params args)
                then incr declined)
          | _ -> ())
    | TLocated (_, t) -> walk t
    | TLet (_, e1, e2) ->
        walk e1;
        walk e2
    | TIf (c, t, e) ->
        walk c;
        walk t;
        walk e
    | TSelect (r, _) -> walk r
    | THalt t -> walk t
    | TConstr (_, fields) -> List.iter walk fields
    | TCase (s, branches) -> walk s; List.iter walk branches
    | TValue _ | TVar _ | TError _ -> ()
  in
  walk body;
  (!has_carrying_arg, !sites, !declined, !totality_declined)

let make_input body : Cabol_backend.Backend_input.t =
  {
    program =
      { name = "shrink-diff"; params = [ "ctx" ]; body; var_encodings = [] };
    source_files = [];
    field_strategy = Cabol_backend.Backend_input.No_fields;
    language_id = "cabol";
    language_version = "0.0.0";
    purpose = None;
    source_map_locs = None;
  }

let config : Cabol_backend.Backend_config.t =
  {
    (Cabol_backend.Backend_config.default ()) with
    optimization = O.O3;
    pretty = true;
    emit_source_map = false;
    deterministic_seed = "shrink-diff";
  }

(* [Bool false] is required: the computed-head witness (finding 1)
   diverges only when the skipped branch is taken — with [true] both
   sides evaluate the failing call. *)
let fixed_inputs =
  [
    Cabol_uplc.Uplc_ast.Unit;
    Bool true;
    Bool false;
    Integer (Z.of_int 3);
  ]

type side =
  | Compiled of string list
  | NoArtifact of string
  | Exn of string

let side_tag = function
  | Compiled _ -> "compiled"
  | NoArtifact _ -> "no-artifact"
  | Exn _ -> "exn"

(* Full per-body result: the compared outcome plus the compiled UPLC
   text when compilation succeeded (used for the pluc sample dump). *)
let compile_full body =
  let outcome =
    try
      let result =
        Cabol_backend.Compile.compile_from_cps config (make_input body)
      in
      match result.Cabol_backend.Compile.artifacts with
      | Some arts -> `Ok arts
      | None ->
          `NoArtifact
            (String.concat "; "
               (List.map Cabol_backend.Diagnostic.to_string result.diagnostics))
    with exn -> `Exn (Printexc.to_string exn)
  in
  match outcome with
  | `NoArtifact diagnostics -> (NoArtifact diagnostics, None)
  | `Exn msg -> (Exn msg, None)
  | `Ok arts ->
      let program = arts.Cabol_backend.Backend_artifacts.uplc_program in
      let evals =
        List.map
          (fun arg ->
            Cabol_backend.Eval_reference.string_of_outcome
              (Cabol_backend.Eval_reference.run_applied program [ arg ]))
          fixed_inputs
      in
      ( Compiled evals,
        Some arts.Cabol_backend.Backend_artifacts.uplc_text )

(* The shrink-disabled side runs in a forked child (one fork per test):
   the child sets [CABOL_DEBUG_CPS_DISABLE=shrink] in its own environment
   and marshals its results back, so this process's environment — which
   OUnit requires to stay unchanged — is never touched. The debug gate
   reads the environment dynamically, so the child observes the setting. *)
let compile_off_sides bodies =
  let rd, wr = Unix.pipe () in
  match Unix.fork () with
  | 0 ->
      Unix.close rd;
      Unix.putenv "CABOL_DEBUG_CPS_DISABLE" "shrink";
      let channel = Unix.out_channel_of_descr wr in
      (try Marshal.to_channel channel (List.map compile_full bodies) [] with _ -> ());
      close_out channel;
      Unix._exit 0
  | pid ->
      Unix.close wr;
      let channel = Unix.in_channel_of_descr rd in
      let outcomes : (side * string option) list = Marshal.from_channel channel in
      close_in channel;
      let _, _ = Unix.waitpid [] pid in
      outcomes
  | exception _ -> List.map (fun _ -> (Exn "fork failed", None)) bodies

let write_file dir name text =
  let channel = open_out (Filename.concat dir name) in
  output_string channel text;
  close_out channel

let test_shrink_differential _ =
  let log_lines = ref [] in
  let emit line = log_lines := line :: !log_lines in
  let valid = ref 0 in
  let skipped = ref 0 in
  let agreed = ref 0 in
  let divergences = ref [] in
  let dumped = ref 0 in
  let shrink_fired = ref 0 in
  let artifacts_differ = ref 0 in
  let hist_ok = ref 0 in
  let hist_noart = ref 0 in
  let hist_exn = ref 0 in
  let hist_accept = ref 0 in
  let hist_reject = ref 0 in
  (match dump_dir with
  | Some dir -> (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ())
  | None -> ());
  let valid_bodies = ref [] in
  for i = 0 to seeds - 1 do
    let seed = seed_start + i in
    let body = gen_body seed in
    let prog =
      { name = "shrink-diff"; params = [ "ctx" ]; body; var_encodings = [] }
    in
    if (Cabol_cps.Cps_validator.validate_program prog).errors <> [] then (
      incr skipped;
      emit (Printf.sprintf "seed %d: SKIP (ill-formed)" seed))
    else (
      incr valid;
      valid_bodies := (seed, body) :: !valid_bodies)
  done;
  (* Fixed witnesses run with every configuration, so the bounded
     default run detects the M3/M4/M5/M6 power mutations (see above). *)
  List.iter
    (fun (seed, body) ->
      let prog =
        { name = "shrink-diff"; params = [ "ctx" ]; body; var_encodings = [] }
      in
      if (Cabol_cps.Cps_validator.validate_program prog).errors <> [] then (
        incr skipped;
        emit (Printf.sprintf "seed %d: SKIP (ill-formed)" seed))
      else (
        incr valid;
        valid_bodies := (seed, body) :: !valid_bodies))
    [ (-1, witness_computed_head); (-2, witness_non_tail_halt);
      (-3, witness_shadowed_cont) ];
  let valid_bodies = List.rev !valid_bodies in
  List.iter
    (fun (_, body) ->
      if not (Cabol_cps.Cps_ast.semantic_equal body (Cabol_cps.Optimize.shrink_fixpoint body)) then
        incr shrink_fired)
    valid_bodies;
  let off_full = compile_off_sides (List.map snd valid_bodies) in
  List.iter2
    (fun (seed, body) (off_side, off_text) ->
      let on_side, on_text = compile_full body in
      (match (on_text, off_text) with
      | Some a, Some b -> if a <> b then incr artifacts_differ
      | _ -> ());
      (match on_side with
      | Compiled evals ->
          incr hist_ok;
          List.iter
            (fun e ->
              if String.length e >= 7 && String.sub e 0 7 = "Success" then incr hist_accept
              else incr hist_reject)
            evals
      | NoArtifact _ -> incr hist_noart
      | Exn _ -> incr hist_exn);
      let agree =
        side_tag on_side = side_tag off_side
        &&
        match (on_side, off_side) with
        | Compiled a, Compiled b -> a = b
        | NoArtifact _, NoArtifact _ -> true
        | Exn a, Exn b -> a = b
        | _ -> false
      in
      (match (dump_dir, on_side, off_side, on_text, off_text) with
      | Some dir, Compiled on_evals, Compiled off_evals, Some on_uplc, Some off_uplc
        when !dumped < dump_count ->
          write_file dir (Printf.sprintf "%d.on.uplc" seed) on_uplc;
          write_file dir (Printf.sprintf "%d.off.uplc" seed) off_uplc;
          let quote s = Printf.sprintf "%S" s in
          emit
            (Printf.sprintf "manifest %d on=[%s] off=[%s]" seed
               (String.concat ";" (List.map quote on_evals))
               (String.concat ";" (List.map quote off_evals)));
          incr dumped
      | _ -> ());
      if agree then incr agreed
      else (
        divergences := seed :: !divergences;
        let show = function
          | Compiled evals -> "compiled [" ^ String.concat " | " evals ^ "]"
          | NoArtifact diagnostics -> "no-artifact (" ^ diagnostics ^ ")"
          | Exn msg -> "exn (" ^ msg ^ ")"
        in
        emit
          (Printf.sprintf "seed %d: DIVERGE on=%s off=%s" seed (show on_side)
             (show off_side));
        emit
          (Printf.sprintf "seed %d term: %s" seed
             (Cabol_cps.Cps_pp.term_to_string body));
        emit
          (Printf.sprintf "seed %d shrunk: %s" seed
             (Cabol_cps.Cps_pp.term_to_string
                (Cabol_cps.Optimize.shrink_fixpoint body)))))
    valid_bodies off_full;
  (* F1-R2 power survey over the valid bodies: terms with a
     continuation-name-carrying call-site argument, rule-2B sites seeing
     such an argument, sites where the F1-R2 guard
     (args_conts_safe_in_body, mirrored by arg_cont_captured_here)
     declines the inline, and structural rule-2B sites where the
     rule-2B totality guard (cps_may_fail, mirrored by may_fail_here)
     declines the inline. *)
  let survey_terms = ref 0 in
  let survey_sites = ref 0 in
  let survey_declined = ref 0 in
  let survey_totality_declined = ref 0 in
  List.iter
    (fun (_, body) ->
      let has, sites, declined, totality = survey_body body in
      if has then incr survey_terms;
      survey_sites := !survey_sites + sites;
      survey_declined := !survey_declined + declined;
      survey_totality_declined := !survey_totality_declined + totality)
    valid_bodies;
  let summary =
    Printf.sprintf
      "seeds=%d start=%d valid=%d skipped=%d agreed=%d divergences=%d dumped=%d shrink_fired=%d artifacts_differ=%d ok=%d noart=%d exn=%d accept_evals=%d reject_evals=%d contarg_terms=%d rule2b_sites=%d f1r2_declined=%d totality_declined=%d"
      seeds seed_start !valid !skipped !agreed (List.length !divergences) !dumped
      !shrink_fired !artifacts_differ !hist_ok !hist_noart !hist_exn !hist_accept
      !hist_reject !survey_terms !survey_sites !survey_declined
      !survey_totality_declined
  in
  emit summary;
  (match log_path with
  | Some path ->
      let channel = open_out path in
      List.iter
        (fun line -> output_string channel (line ^ "\n"))
        (List.rev !log_lines);
      close_out channel
  | None -> ());
  print_string (summary ^ "\n");
  flush stdout;
  assert_bool
    ("no ill-formed terms expected, skipped=" ^ string_of_int !skipped)
    (!skipped = 0);
  assert_bool
    (Printf.sprintf "shrink divergences at seeds: %s"
       (String.concat "," (List.map string_of_int (List.rev !divergences))))
    (!divergences = [])

(* Array-naming differential (shrinkdiff-r5 finding R3): the array
   argument jumps to an outer continuation whose name is spelled like
   a binder the idx>=2 lowering mints ("tail_<n>_k_k_<m>",
   "tail_<n>_<m>"), so the pre-fix lowering rebinds the jump and the
   script accepts. The bug sits in the array pass, which runs at O2/O3
   but never at O1 — so O1 is the reference: same pipeline, same
   reference evaluator, only the optimization level differs, and the
   avoid-set mutation cannot affect the O1 side. Sound because the
   array argument jumps before [PListNth] runs, so the O1 verdict
   equals the true semantics (reject); any O3/O1 divergence is a
   miscompile in O2/O3-only passes. Every body is shrink-inert (no
   [TLet], no inlinable continuation: asserted below), pinning
   attribution to the array pass rather than shrink. *)
let array_cont_pool = [| "tail_1_k_k_1"; "tail_2_k_k_1"; "tail_1_k_k_2"; "h" |]

let array_arg =
  let num n = Cabol_uplc.Uplc_ast.Integer (Z.of_int n) in
  (* [List (ty, items)] takes the ELEMENT type: rows hold integers, the
     outer list holds integer lists (round-4 review: one level deeper
     serialized as (list (list (list integer))), which pluc rejects). *)
  let row a b =
    Cabol_uplc.Uplc_ast.List (Cabol_uplc.Uplc_ast.TyInteger, [ num a; num b ])
  in
  Cabol_uplc.Uplc_ast.List
    ( Cabol_uplc.Uplc_ast.TyList Cabol_uplc.Uplc_ast.TyInteger,
      [ row 1 2; row 3 4; row 5 6 ] )

let gen_array_body seed =
  let rng = Random.State.make [| seed; 0xA44A1 |] in
  let h =
    array_cont_pool.(Random.State.int rng (Array.length array_cont_pool))
  in
  let idx = 2 + Random.State.int rng 2 in
  let unit = TValue VUnit in
  TLetCont
    ( h, [ "r" ], TError "gen-array-outer",
      TLetCont
        ( "done", [ "v" ], THalt (TVar "v"),
          TPrimApp
            ( PListNth,
              [ TPrimApp (PChooseUnit, [ unit; TVar "ctx" ], h);
                TValue (VInt idx) ],
              "done" ) ) )

(* Fixed witness (shrinkdiff-r5): the reviewer probe verbatim — outer
   [tail_1_k_k_1], index 2, so the pre-fix lowering mints the same
   spelling and rebinds the jump. Runs with every configuration as
   seed -4 so the bounded default run detects the avoid-set mutation:
   O1 rejects while the mutated O3 accepts. *)
let witness_array_capture =
  let unit = TValue VUnit in
  TLetCont
    ( "tail_1_k_k_1", [ "r" ], TError "outer",
      TLetCont
        ( "done", [ "v" ], THalt (TVar "v"),
          TPrimApp
            ( PListNth,
              [ TPrimApp (PChooseUnit, [ unit; TVar "ctx" ], "tail_1_k_k_1");
                TValue (VInt 2) ],
              "done" ) ) )

let eval_array_at level body =
  let result =
    Cabol_backend.Compile.compile_from_cps
      { config with optimization = level }
      (make_input body)
  in
  match result.Cabol_backend.Compile.artifacts with
  | Some arts ->
      Cabol_backend.Eval_reference.string_of_outcome
        (Cabol_backend.Eval_reference.run_applied
           arts.Cabol_backend.Backend_artifacts.uplc_program
           [ array_arg ])
  | None ->
      "no-artifact: "
      ^ String.concat "; "
          (List.map Cabol_backend.Diagnostic.to_string result.diagnostics)

let test_array_naming_differential _ =
  let divergences = ref [] in
  let valid = ref 0 in
  let skipped = ref 0 in
  let check_one seed body =
    let prog =
      { name = "shrink-diff"; params = [ "ctx" ]; body; var_encodings = [] }
    in
    if (Cabol_cps.Cps_validator.validate_program prog).errors <> [] then (
      incr skipped;
      Printf.printf "array seed %d: SKIP (ill-formed)\n%!" seed)
    else (
      incr valid;
      assert_bool
        (Printf.sprintf "array seed %d: shrink must be inert" seed)
        (Cabol_cps.Cps_ast.semantic_equal body
           (Cabol_cps.Optimize.shrink_fixpoint body));
      let o1 = eval_array_at O.O1 body in
      let o3 = eval_array_at O.O3 body in
      if o1 <> o3 then (
        divergences := seed :: !divergences;
        Printf.printf "array seed %d: DIVERGE o1=%s o3=%s term=%s\n%!" seed o1
          o3
          (Cabol_cps.Cps_pp.term_to_string body)))
  in
  for i = 0 to seeds - 1 do
    let seed = seed_start + i in
    check_one seed (gen_array_body seed)
  done;
  check_one (-4) witness_array_capture;
  Printf.printf "array-naming valid=%d skipped=%d divergences=%d\n%!" !valid
    !skipped (List.length !divergences);
  flush stdout;
  assert_bool
    ("no ill-formed array terms expected, skipped=" ^ string_of_int !skipped)
    (!skipped = 0);
  assert_bool
    (Printf.sprintf "array O3/O1 divergences at seeds: %s"
       (String.concat "," (List.map string_of_int (List.rev !divergences))))
    (!divergences = [])

let suite =
  "shrink differential"
  >::: [ "O3 shrink on/off agrees on generated terms" >:: test_shrink_differential;
         "array naming O3 agrees with O1" >:: test_array_naming_differential ]

let () = run_test_tt_main suite
