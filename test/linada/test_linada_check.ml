(** LinAda Wave 1 ownership gates: every linear-soundness hole from
    the adversarial review must be rejected with its exact code, and
    every accepted program must lower with zero compiler-fallback
    [linada:] [EReject]s, zero [EHalt], zero [EListMem]. *)
open OUnit2
module D = Cabol_backend.Diagnostic
module L = Cabol_linada.Linada
module IR = Cabol_backend.Cardano_ir

let root =
  let rec up dir n =
    if n = 0 then Sys.getcwd ()
    else if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else up (Filename.dirname dir) (n - 1)
  in
  up (Sys.getcwd ()) 8

let read_file path = In_channel.with_open_bin path In_channel.input_all

let codes ds = List.map (fun d -> d.D.code) ds

let expect_ok label src =
  let ds = L.check_diags ~path:(label ^ ".lina") src in
  assert_bool (label ^ ": expected ok, got " ^ String.concat "," (codes ds))
    (not (D.has_error ds))

let expect_err label code src =
  let ds = L.check_diags ~path:(label ^ ".lina") src in
  assert_bool
    (Printf.sprintf "%s: expected %s, got [%s]" label code (String.concat "," (codes ds)))
    (List.exists (fun d -> d.D.code = code) ds)

let spend body =
  {|validator V {
  datum record D @0 { beneficiary: Pkh, deadline: PosixTime, h32: Hash32, pol: PolicyId }
  redeemer opaque R;
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
|} ^ body ^ {|
  }
}|}

let gate_fn =
  {|fn gate(a: OwnInput, h: Pkh) -> Bool { settle_lovelace(a, h, 0); return true; }|}

let test_accepts _ =
  expect_ok "minimal settle" (spend {|
    settle_lovelace(own, datum.beneficiary, 0);
    return true;
  |});
  expect_ok "borrow reads" (spend {|
    let lov = (&own).lovelace();
    require(lov >= 0);
    settle_lovelace(own, datum.beneficiary, lov);
    return true;
  |});
  expect_ok "move alias" (spend {|
    let o2 = own;
    settle_lovelace(o2, datum.beneficiary, 0);
    return true;
  |});
  expect_ok "reject consumes" (spend {|
    reject(own, "nope");
  |});
  expect_ok "fn move param" ("validator W { datum record D @0 { beneficiary: Pkh } redeemer opaque R; " ^ gate_fn ^ {| spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { return gate(own, datum.beneficiary); } }|});
  expect_ok "destructure copy record" {|validator W { datum record D @0 { beneficiary: Pkh } linear record Box @0 { v: Int } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let b = Box { v: 3 }; let Box { v } = b; require(v == 3); settle_lovelace(own, datum.beneficiary, 0); return true; } }|}

let test_dropped _ =
  expect_err "bare return true" "LINA-E-LIN03" (spend {| return true; |});
  expect_err "scope-exit drop in branch" "LINA-E-LIN02"
    (spend {|
      if tx.signed_by(datum.beneficiary) {
        let tt = thread_token(&own, datum.pol, "NFT");
      }
      settle_lovelace(own, datum.beneficiary, 0);
      return true;
    |});
  expect_err "expr stmt drops linear" "LINA-E-LIN02"
    (spend {|
      thread_token(&own, datum.pol, "NFT");
      settle_lovelace(own, datum.beneficiary, 0);
      return true;
    |})

let test_double_and_alias _ =
  let pre =
    {|validator V {
  datum record D @0 { beneficiary: Pkh }
  linear record Box @0 { v: Int }
  redeemer opaque R;
  fn consume2(a: Box, b: Box) -> Bool { let Box { v } = a; let Box { v as v2 } = b; return v == v2; }
  fn borrow2(&a: Box, b: Box) -> Bool { let Box { v } = b; return v > 0; }
  spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool {
|} in
  let post = {| } }|} in
  expect_err "f(r, r) double move" "LINA-E-LIN01"
    (pre ^ {| let r = Box { v: 1 }; let q = consume2(r, r); settle_lovelace(own, datum.beneficiary, 0); return q; |} ^ post);
  expect_err "f(r, &r) alias+move" "LINA-E-LIN01"
    (pre ^ {| let r = Box { v: 1 }; let q = consume2(r, &r); settle_lovelace(own, datum.beneficiary, 0); return q; |} ^ post);
  expect_err "f(&r, r) borrow-then-move" "LINA-E-LIN01"
    (pre ^ {| let r = Box { v: 1 }; let q = borrow2(&r, r); settle_lovelace(own, datum.beneficiary, 0); return q; |} ^ post);
  expect_err "settle twice" "LINA-E-LIN01"
    (spend {|
      settle_lovelace(own, datum.beneficiary, 0);
      settle_lovelace(own, datum.beneficiary, 0);
      return true;
    |});
  expect_err "double settle via alias" "LINA-E-LIN01"
    (spend {|
      let o2 = own;
      settle_lovelace(o2, datum.beneficiary, 0);
      settle_lovelace(own, datum.beneficiary, 0);
      return true;
    |})

let test_branch_asymmetry _ =
  expect_err "if consumes one branch only" "LINA-E-LIN04"
    (spend {|
      if tx.signed_by(datum.beneficiary) {
        settle_lovelace(own, datum.beneficiary, 0);
      }
      return true;
    |});
  expect_err "&& conditional RHS move" "LINA-E-LIN04"
    ("validator W { datum record D @0 { beneficiary: Pkh } redeemer opaque R; " ^ gate_fn ^ {| spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let ok = tx.signed_by(datum.beneficiary) && gate(own, datum.beneficiary); if ok { return true; } else { reject(own, "no"); } } }|});
  expect_err "|| conditional RHS move" "LINA-E-LIN04"
    ("validator W { datum record D @0 { beneficiary: Pkh } redeemer opaque R; " ^ gate_fn ^ {| spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let ok = tx.signed_by(datum.beneficiary) || gate(own, datum.beneficiary); if ok { return true; } else { reject(own, "no"); } } }|});
  (* both branches consume identically: accepted *)
  expect_ok "symmetric branches" (spend {|
    if tx.signed_by(datum.beneficiary) {
      settle_lovelace(own, datum.beneficiary, 0);
      return true;
    } else {
      reject(own, "unsigned");
    }
  |})

let test_containers_and_option _ =
  expect_err "Option<Linear> drop" "LINA-E-LIN03"
    (spend {|
      let o = Some(own);
      return true;
    |});
  expect_ok "Option<Linear> consumed via match" (spend {|
    let o = Some(own);
    match o {
      Some(o2) => { settle_lovelace(o2, datum.beneficiary, 0); return true; }
      None => { return true; }
    }
  |});
  expect_err "List<OwnInput> field" "LINA-E-LINEAR-CONTAINER"
    {|validator V { datum record D @0 { items: List<OwnInput> } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { return true; } }|};
  expect_err "Map<Pkh, OwnInput> field" "LINA-E-LINEAR-CONTAINER"
    {|validator V { datum record D @0 { items: Map<Pkh, OwnInput> } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { return true; } }|};
  expect_err "List<linear record> field" "LINA-E-LINEAR-CONTAINER"
    {|validator V { linear record Box @0 { v: Int } datum record D @0 { items: List<Box> } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { return true; } }|}

let test_assign_and_partial _ =
  expect_err ":= on linear" "LINA-E-LIN07"
    (spend {|
      own := own;
      return true;
    |});
  expect_err "partial move r.f" "LINA-E-LIN08"
    {|validator V { linear record Wrap @0 { inner: OwnInput } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let w = Wrap { inner: own }; let x = w.inner; settle_lovelace(x, datum.beneficiary, 0); return true; } }|};
  expect_err "partial destructure linear" "LINA-E-LIN02"
    {|validator V { linear record Pair @0 { a: Int, b: Int } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let p = Pair { a: 1, b: 2 }; let Pair { a } = p; require(a == 1); settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_ok "let mut copy accumulator" (spend {|
    let mut n = 0;
    n := n + 1;
    settle_lovelace(own, datum.beneficiary, 0);
    return n == 1;
  |})

let test_purpose_and_sigs _ =
  expect_err "own_policy in spending" "LINA-E-PURP01"
    (spend {|
      let p = own_policy();
      settle_lovelace(own, datum.beneficiary, 0);
      return p == datum.beneficiary;
    |});
  expect_err "mint primitive in spending" "LINA-E-PURP01"
    (spend {|
      burn_only(own);
      return true;
    |});
  expect_err "missing own param" "LINA-E-LIN06"
    {|validator V { datum record D @0 { x: Int } redeemer opaque R; spending validate(datum: D, redeemer: R) -> Bool { return true; } }|};
  expect_err "ambient own_input()" "LINA-E-TYPE01"
    (spend {|
      let o2 = own_input();
      settle_lovelace(own, datum.beneficiary, 0);
      return true;
    |});
  expect_err "move in for fold" "LINA-E-LIN05"
    (spend {|
      for x in tx.inputs {
        settle_lovelace(own, datum.beneficiary, 0);
      }
      return true;
    |});
  expect_ok "borrow in for fold" (spend {|
    let mut n = 0;
    for x in tx.inputs {
      n := n + (&own).lovelace();
    }
    settle_lovelace(own, datum.beneficiary, n);
    return true;
  |})

let test_nominal_and_schema _ =
  expect_err "Pkh vs Hash32 nominal" "LINA-E-TYPE01"
    (spend {|
      settle_lovelace(own, datum.h32, 0);
      return true;
    |});
  expect_err "recursive schema" "LINA-E-CODEC"
    {|validator V { record Node @0 { child: Node } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_err "BLS in datum" "LINA-E-CODEC"
    {|validator V { datum record D @0 { g: BlsG1 } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { return true; } }|};
  expect_err "alias range inverted" "LINA-E-TYPE01"
    {|validator V { type Bad = Int range 100..0; datum record D @0 { x: Int } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { return true; } }|};
  (* exponential DAG schema R0..R30 must be refused by node/depth caps *)
  let dag =
    let parts = ref [] in
    for i = 30 downto 0 do
      let body =
        if i = 30 then "x: Int"
        else Printf.sprintf "a: R%d, b: R%d" (i + 1) (i + 1)
      in
      parts := Printf.sprintf "record R%d @0 { %s }" i body :: !parts
    done;
    String.concat "\n" !parts
  in
  expect_err "DAG schema bomb" "LINA-E-CODEC"
    ("validator V { " ^ dag ^ {| datum record D @0 { root: R0 } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { return true; } }|});
  expect_err "oversized literal" "LINA-E-LIT"
    (spend ("let big = " ^ String.make 100 '9' ^ "; settle_lovelace(own, datum.beneficiary, 0); return big > 0;"))

let test_param_linear _ =
  expect_err "linear script param" "LINA-E-PARAM01"
    {|validator V { params { cap: OwnInput } datum record D @0 { x: Int } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { settle_lovelace(own, datum.beneficiary, 0); return true; } }|}

(* ---------- zero fallback reject walker ---------- *)

let rec walk_expr acc e =
  let acc =
    match e with
    | IR.EReject (_, msg, _) -> msg :: acc
    | IR.EHalt _ -> "__EHALT__" :: acc
    | _ -> acc
  in
  let subs =
    match e with
    | IR.ELet (_, _, a, b, _) -> [ a; b ]
    | IR.ECall (_, args, _) -> args
    | IR.EUnop (_, a, _) -> [ a ]
    | IR.EBinop (_, a, b, _) -> [ a; b ]
    | IR.ETernop (_, a, b, c, _) -> [ a; b; c ]
    | IR.EIf (a, b, c, _) -> [ a; b; c ]
    | IR.EDispatch (arms, _) -> List.map (fun a -> a.IR.dispatch_body) arms
    | IR.EMakeRecord (_, xs, _) -> xs
    | IR.EProject (a, _, _) -> [ a ]
    | IR.EMakeVariant (_, _, xs, _) -> xs
    | IR.EMatchVariant (a, arms, _) -> a :: List.map (fun x -> x.IR.arm_body) arms
    | IR.ETxInProj (_, a, _) -> [ a ]
    | IR.ETxOutProj (p, a, _) -> a :: IR.txout_payloads p
    | IR.EFold (spec, _) ->
        [ spec.IR.fold_acc_init; spec.IR.fold_body ]
        @ (match spec.IR.fold_pred with Some pr -> [ pr ] | None -> [])
        @ (match spec.IR.fold_coll with IR.UserList u -> [ u ] | _ -> [])
    | IR.EFindUnique (spec, _) ->
        [ spec.IR.find_pred; spec.IR.find_body ]
        @ (match spec.IR.find_coll with IR.UserList u -> [ u ] | _ -> [])
    | IR.EForRange (spec, _) ->
        [ spec.IR.for_lo; spec.IR.for_hi; spec.IR.for_acc_init; spec.IR.for_body ]
    | IR.EMapFold (spec, _) ->
        [ spec.IR.map_fold_map; spec.IR.map_fold_acc_init; spec.IR.map_fold_body ]
    | IR.EValueQty (a, b, c, _) -> [ a; b; c ]
    | IR.EValueLovelace (a, _) -> [ a ]
    | IR.ERequire (a, _) -> [ a ]
    | IR.EMintQty (a, b, _) -> [ a; b ]
    | IR.EListCons (a, b, _) -> [ a; b ]
    | IR.EListRev (a, _) -> [ a ]
    | IR.EListAt (a, b, _) -> [ a; b ]
    | IR.EListLen (a, _) -> [ a ]
    | IR.EListMem (a, b, _) -> [ a; b ]
    | IR.EMapAt (a, b, _) -> [ a; b ]
    | IR.EMapKeys (a, _) -> [ a ]
    | IR.EMapEntries (a, _) -> [ a ]
    | IR.EMapLookup (a, b, _) -> [ a; b ]
    | _ -> []
  in
  List.fold_left walk_expr acc subs

let test_zero_fallback _ =
  let check_src label src =
    match L.program_of_source ~path:(label ^ ".lina") src with
    | Error ds ->
        assert_failure
          (label ^ ": program_of_source failed: "
           ^ String.concat "; " (List.map D.to_string ds))
    | Ok prog ->
        let msgs =
          List.fold_left (fun acc f -> walk_expr acc f.IR.fn_body)
            (walk_expr [] prog.IR.body) prog.IR.fns
        in
        assert_bool (label ^ ": EHalt present") (not (List.mem "__EHALT__" msgs));
        assert_bool (label ^ ": EListMem present") (not (List.mem "__ELISTMEM__" msgs));
        let fallback =
          List.filter
            (fun m ->
              String.length m >= 7 && String.sub m 0 7 = "linada:")
            msgs
        in
        assert_bool
          (Printf.sprintf "%s: compiler-fallback rejects present: [%s]" label
             (String.concat "; " fallback))
          (fallback = [])
  in
  List.iter
    (fun name ->
      let p1 = Filename.concat root ("examples/linada/" ^ name) in
      let p2 = Filename.concat root ("examples/hydra_doom/" ^ name) in
      let path = if Sys.file_exists p1 then p1 else p2 in
      check_src name (read_file path))
    [ "vesting.lina"; "escrow.lina"; "mint_policy.lina"; "treasury_split.lina";
      "payout_invariants.lina" ];
  check_src "settle snippet"
    (spend {| settle_lovelace(own, datum.beneficiary, 0); return true; |});
  check_src "reject snippet" (spend {| reject(own, "user says no"); |})

let suite =
  "linada_check" >::: [
    "accepts" >:: test_accepts;
    "dropped linear" >:: test_dropped;
    "double/alias moves" >:: test_double_and_alias;
    "branch asymmetry + &&/||" >:: test_branch_asymmetry;
    "containers + Option<Linear>" >:: test_containers_and_option;
    "assign + partial moves" >:: test_assign_and_partial;
    "purpose + signatures" >:: test_purpose_and_sigs;
    "nominal + schema caps" >:: test_nominal_and_schema;
    "linear script param" >:: test_param_linear;
    "zero fallback walker" >:: test_zero_fallback;
  ]

let () = run_test_tt_main suite
