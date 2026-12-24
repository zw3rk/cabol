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
    | IR.EListMem _ -> "__ELISTMEM__" :: acc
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


(* ---------- C1: shadowing must never hide a live linear ---------- *)

let test_c1_shadowing _ =
  expect_err "shadow by copy let" "LINA-E-LIN02"
    (spend {| let own = 1; return true; |});
  expect_err "shadow by linear let" "LINA-E-LIN02"
    {|validator V { datum record D @0 { beneficiary: Pkh } linear record Box @0 { v: Int } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let own = Box { v: 1 }; let Box { v } = own; require(v == 1); return true; } }|};
  expect_err "shadow by destructure" "LINA-E-LIN02"
    (spend {| let D { beneficiary as own } = datum; settle_lovelace(own, datum.beneficiary, 0); return true; |});
  expect_err "shadow by match binder" "LINA-E-LIN02"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer variant RR { Go @0 (x: Int) } spending validate(own: OwnInput, datum: D, redeemer: RR) -> Bool { match redeemer { Go(own) => { settle_lovelace(own, datum.beneficiary, 0); return true; } } } }|};
  expect_err "shadow inside if branch" "LINA-E-LIN02"
    {|validator V { datum record D @0 { beneficiary: Pkh } linear record Box @0 { v: Int } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { if tx.signed_by(datum.beneficiary) { let own = Box { v: 99 }; } settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_err "duplicate fn params" "LINA-E-DUP"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; fn drop2(x: OwnInput, x: Int) -> Bool { return true; } spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_err "duplicate destructure binders" "LINA-E-DUP"
    {|validator V { datum record D @0 { beneficiary: Pkh, deadline: PosixTime } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let D { beneficiary as x, deadline as x } = datum; settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_err "duplicate match binders" "LINA-E-DUP"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer variant RR { Go @0 (x: Int, y: Int) } spending validate(own: OwnInput, datum: D, redeemer: RR) -> Bool { match redeemer { Go(a, a) => { settle_lovelace(own, datum.beneficiary, 0); return true; } } } }|}

(* ---------- C2: borrows never escape / launder ---------- *)

let test_c2_borrows _ =
  expect_err "borrow returned from fn" "LINA-E-LIN06"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; fn clone_own(&x: OwnInput) -> &OwnInput { return x; } spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let f = clone_own(&own); settle_lovelace(f, datum.beneficiary, 0); settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_err "annotated borrow forged to owned" "LINA-E-LIN01"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; fn dup(&x: OwnInput, h: Pkh) -> Bool { let r: &OwnInput = x; let o1 = r; let o2 = r; settle_lovelace(o1, h, 0); settle_lovelace(o2, h, 0); return true; } spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { return dup(&own, datum.beneficiary); } }|};
  expect_err "borrow stored in record" "LINA-E-LIN06"
    {|validator V { record Hold @0 { r: &OwnInput } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let h = Hold { r: &own }; settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_err "destructure of &w extracts owned" "LINA-E-LIN08"
    {|validator V { linear record Wrap @0 { inner: OwnInput } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let w = Wrap { inner: own }; let Wrap { inner as o1 } = &w; settle_lovelace(o1, datum.beneficiary, 0); return true; } }|};
  expect_err "borrow in alias" "LINA-E-LIN06"
    {|validator V { type R = &OwnInput; datum record D @0 { beneficiary: Pkh } redeemer opaque R2; spending validate(own: OwnInput, datum: D, redeemer: R2) -> Bool { settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_err "borrow in List field" "LINA-E-LIN06"
    {|validator V { datum record D @0 { beneficiary: Pkh, rs: List<&OwnInput> } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { settle_lovelace(own, datum.beneficiary, 0); return true; } }|}

(* ---------- C3: six drop/double-move/forgery holes ---------- *)

let test_c3_holes _ =
  expect_err "unused fn linear param falls through" "LINA-E-LIN02"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; fn drop_it(x: OwnInput) { } spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { drop_it(own); return true; } }|};
  expect_err "affine launders linear field" "LINA-E-TYPE01"
    {|validator V { affine record Launder @0 { inner: OwnInput } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let x = Launder { inner: own }; return true; } }|};
  expect_err "temp field drop" "LINA-E-LIN02"
    {|validator V { linear record Wrap @0 { inner: OwnInput, tag: Int } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let x = Wrap { inner: own, tag: 42 }.tag; return x == 42; } }|};
  expect_err "temp method drop" "LINA-E-LIN02"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; fn id(o: OwnInput) -> OwnInput { return o; } spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let lov = id(own).lovelace(); return lov >= 0; } }|};
  expect_err "equality on linear" "LINA-E-LIN01"
    (spend {| let ok = own == own; return ok; |});
  expect_err "destructure rvalue non-exhaustive" "LINA-E-LIN02"
    {|validator V { linear record Pair @0 { a: Int, o: OwnInput } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let Pair { a } = Pair { a: 1, o: own }; return a == 1; } }|};
  expect_err "for header double move" "LINA-E-LIN01"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; fn spendamt(o: OwnInput, h: Pkh) -> Int { settle_lovelace(o, h, 0); return 0; } spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { for i in 0..spendamt(own, datum.beneficiary) { } settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_err "decode ThreadToken forges capability" "LINA-E-CODEC"
    (spend {| let fake = decode<ThreadToken>(redeemer); return true; |});
  expect_err "decode OwnInput forges capability" "LINA-E-CODEC"
    (spend {| let fake = decode<OwnInput>(redeemer); return true; |});
  expect_err "decode from Bytes refused" "LINA-E-TYPE01"
    {|validator V { datum record D @0 { beneficiary: Pkh, raw: Bytes } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let v = decode<Int>(datum.raw); require(v == 7); settle_lovelace(own, datum.beneficiary, 0); return true; } }|}

(* ---------- H1: reject discharges every live linear ---------- *)

let test_h1_reject _ =
  expect_err "reject(msg) with live own" "LINA-E-LIN03"
    (spend {| if tx.signed_by(datum.beneficiary) { reject("forgot own!"); } else { settle_lovelace(own, datum.beneficiary, 0); return true; } |});
  expect_err "reject drops thread token" "LINA-E-LIN03"
    (spend {| let tt = thread_token(&own, datum.pol, "NFT"); reject(own, "dropped tt"); |});
  expect_err "reject borrowed handle" "LINA-E-LIN01"
    (spend {| reject(&own, "borrowed"); |});
  expect_err "reject copy handle" "LINA-E-LIN01"
    (spend {| reject(42, "copy"); |});
  expect_err "return reject leaves token" "LINA-E-LIN03"
    (spend {| let tt = thread_token(&own, datum.pol, "NFT"); return reject(own, "dropped tt"); |});
  expect_ok "reject discharges all handles"
    (spend {| let tt = thread_token(&own, datum.pol, "NFT"); reject(own, tt, "both gone"); |})

(* ---------- H3/H4 + M3 parser/const bits ---------- *)

let test_h3_no_crash _ =
  expect_err "cyclic consts" "LINA-E-TYPE01"
    {|const A: Int = B; const B: Int = A; validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { settle_lovelace(own, datum.beneficiary, A); return true; } }|};
  expect_err "bogus destructure field (no Not_found)" "LINA-E-TYPE01"
    (spend {| let D { bogus } = datum; settle_lovelace(own, datum.beneficiary, 0); return true; |});
  (* huge constant range: clean compile, no Z.Overflow *)
  (match
     L.program_of_source ~path:"huge.lina"
       (spend {| for i in 0..100000000000000000000 { } settle_lovelace(own, datum.beneficiary, 0); return true; |})
   with
  | Ok _ -> ()
  | Error ds ->
      assert_failure
        ("huge range: " ^ String.concat "; " (List.map D.to_string ds)));
  expect_err "expr-if without else" "LINA-E-PARSE"
    (spend {| let u = if true { require(true); }; settle_lovelace(own, datum.beneficiary, 0); return true; |});
  expect_ok "expr-if with else"
    (spend {| let u = if true { require(true); } else { require(true); }; settle_lovelace(own, datum.beneficiary, 0); return true; |})

let test_m3_parser_consts _ =
  expect_ok "empty record and variant"
    {|validator V { record Empty @0 { } variant EV { } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_ok "trailing commas"
    {|validator V { datum record D @0 { beneficiary: Pkh, } redeemer variant RR { Go @0 (x: Int,), } spending validate(own: OwnInput, datum: D, redeemer: RR) -> Bool { match redeemer { Go(x,) => { require(x == x); } } settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_err "duplicate params block" "LINA-E-PARSE"
    {|validator V { params { a: Int } params { b: Int } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_ok "untyped const inferred"
    {|const X = 10; validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { require(X == 10); settle_lovelace(own, datum.beneficiary, 0); return true; } }|}

let test_h2_lowering_ok _ =
  let ok_src label src =
    match L.program_of_source ~path:(label ^ ".lina") src with
    | Ok _ -> ()
    | Error ds ->
        assert_failure
          (label ^ ": " ^ String.concat "; " (List.map D.to_string ds))
  in
  ok_src "option owninput"
    (spend {| let o = Some(own); match o { Some(o2) => { settle_lovelace(o2, datum.beneficiary, 0); return true; } None => { return true; } } |});
  ok_src "tuple fn"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; fn pair(x: Int) -> (Int, Int) { return (x, x); } fn consume(t: (Int, Int)) -> Bool { return true; } spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let p = pair(21); let ok = consume(p); require(ok); settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  ok_src "tx outputs binding"
    (spend {| let outs = tx.outputs; let sigs = tx.signatories; settle_lovelace(own, datum.beneficiary, 0); return true; |});
  ok_src "mintauth helper fn"
    {|validator V { redeemer opaque R; fn do_burn(a: MintAuth) -> Bool { burn_only(a); return true; } minting policy(auth: MintAuth, redeemer: R) -> Bool { return do_burn(auth); } }|};
  ok_src "mintauth identity fn"
    {|validator V { redeemer opaque R; fn id_auth(a: MintAuth) -> MintAuth { return a; } minting policy(auth: MintAuth, redeemer: R) -> Bool { burn_only(id_auth(auth)); return true; } }|};
  ok_src "non-own param name destructure"
    {|validator V { linear record Wrap @0 { inner: OwnInput } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(inp: OwnInput, datum: D, redeemer: R) -> Bool { let Wrap { inner } = Wrap { inner: inp }; settle_lovelace(inner, datum.beneficiary, 0); return true; } }|};
  ok_src "posix fn arg"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; fn after(t: PosixTime) -> Bool { return tx.starts_at_or_after(t); } spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let ok = after(1000); require(ok); settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  ok_src "list literal for fold"
    (spend {| let mut n = 0; let xs = [1, 2, 3]; for x in xs { n := n + x; } settle_lovelace(own, datum.beneficiary, n); return true; |});
  ok_src "certifying two params"
    {|validator V { certifying check(cert: Data, red: Data) -> Bool { return true; } }|};
  expect_err "certifying three params" "LINA-E-LIN06"
    {|validator V { certifying check(cert: Data, red: Data, extra: Pkh) -> Bool { return true; } }|};
  (* 20 sequential ifs: compiles (no 2^n blowup) *)
  let ifs =
    String.concat "\n"
      (List.init 20 (fun _ ->
           "    if tx.signed_by(datum.beneficiary) { require(true); }"))
  in
  ok_src "20 sequential ifs"
    (spend (ifs ^ {| settle_lovelace(own, datum.beneficiary, 0); return true; |}))



(* ---------- N1: Data/TOpaque must never drop or forge linears ---------- *)

let test_n1_data_forgery _ =
  expect_err "N1 Some(own) as Data" "LINA-E-TYPE01"
    (spend {| let leaked: Data = Some(own); settle_lovelace(own, datum.beneficiary, 0); return true; |});
  expect_err "N1 Wrap{own} as Data" "LINA-E-TYPE01"
    {|validator V { linear record Wrap @0 { inner: OwnInput } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let w = Wrap { inner: own }; let leaked: Data = w; return true; } }|};
  expect_err "N1 (own,1) as Data" "LINA-E-TYPE01"
    (spend {| let leaked: Data = (own, 1); settle_lovelace(own, datum.beneficiary, 0); return true; |});
  expect_err "N1 WrapTT{tt} as continue datum" "LINA-E-TYPE01"
    {|validator V { linear record WrapTT @0 { tt: ThreadToken } datum record D @0 { beneficiary: Pkh, pol: PolicyId } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let tt = thread_token(&own, datum.pol, "NFT"); continue_state(own, datum.pol, "NFT", WrapTT { tt: tt }); return true; } }|};
  expect_err "N1 forge Wrap from Data" "LINA-E-TYPE01"
    {|validator V { linear record Wrap @0 { inner: OwnInput } datum record D @0 { beneficiary: Pkh, raw: Data } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let forged: Wrap = datum.raw; return true; } }|};
  (* positive control: Copy data still unifies with Data *)
  expect_ok "N1 copy datum as Data"
    {|validator V { datum record D @0 { beneficiary: Pkh, raw: Data } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let d: Data = datum.raw; require(d == d); settle_lovelace(own, datum.beneficiary, 0); return true; } }|}

(* ---------- N2: borrow escape via containers / let mut ---------- *)

let test_n2_borrow_escape _ =
  expect_err "N2 Some(&own)" "LINA-E-LIN06"
    (spend {| let s = Some(&own); settle_lovelace(own, datum.beneficiary, 0); return true; |});
  expect_err "N2 [&own]" "LINA-E-LIN06"
    (spend {| let xs = [&own]; settle_lovelace(own, datum.beneficiary, 0); return true; |});
  expect_err "N2 (&own,1)" "LINA-E-LIN06"
    (spend {| let t = (&own, 1); settle_lovelace(own, datum.beneficiary, 0); return true; |});
  expect_err "N2 let mut r = &a1; r := &a2" "LINA-E-LIN06"
    {|validator V { affine record A @0 { v: Int } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let a1 = A { v: 1 }; let mut r = &a1; let a2 = A { v: 2 }; r := &a2; return true; } }|};
  expect_err "N2 let mut r = borrow param" "LINA-E-LIN06"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; fn f(&b1: OwnInput, h: Pkh) -> Bool { let mut r = b1; require(h == h); return true; } spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { return f(&own, datum.beneficiary); } }|};
  expect_err "N2 bad SLet annotation" "LINA-E-LINEAR-CONTAINER"
    (spend {| let xs: List<OwnInput> = datum.beneficiary; settle_lovelace(own, datum.beneficiary, 0); return true; |})

(* ---------- N3: return inside expression-position if ---------- *)

let test_n3_expr_if_return _ =
  expect_err "N3 return false swallowed by expr-if" "LINA-E-TYPE01"
    (spend {| let u = if true { settle_lovelace(own, datum.beneficiary, 0); return false; } else { settle_lovelace(own, datum.beneficiary, 0); }; return true; |});
  expect_err "N3 nested return in expr-if match arm" "LINA-E-TYPE01"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer variant RR { Go @0 } spending validate(own: OwnInput, datum: D, redeemer: RR) -> Bool { let u = if true { match redeemer { Go => { return false; } } } else { require(true); }; settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  (* positive controls: reject-diverging and fall-through expr-ifs *)
  expect_ok "N3 reject-diverging expr-if"
    (spend {| let u = if true { reject(own, "a"); } else { reject(own, "b"); }; return true; |});
  expect_ok "N3 fall-through expr-if"
    (spend {| let u = if true { require(true); } else { require(true); }; settle_lovelace(own, datum.beneficiary, 0); return true; |})

(* ---------- R1: outer SAssign inside expression-position if ---------- *)

let test_r1_expr_if_assign _ =
  expect_err "R1 outer assign in expr-if" "LINA-E-TYPE01"
    (spend {| let mut price = 0; let u = if true { price := 1000000; } else { price := 1000000; }; settle_lovelace(own, datum.beneficiary, price); return true; |});
  expect_err "R1 outer assign in one expr-if branch" "LINA-E-TYPE01"
    (spend {| let mut price = 0; let u = if true { price := 1; } else { require(true); }; settle_lovelace(own, datum.beneficiary, price); return true; |});
  (* positive control: assignment to a variable shadowed inside the
     branch targets the inner binding only and stays allowed *)
  expect_ok "R1 shadowed inner assign in expr-if"
    (spend {| let mut price = 0; let u = if true { let mut tmp = 0; tmp := 1; require(tmp == 1); } else { require(true); }; settle_lovelace(own, datum.beneficiary, price); return true; |})

(* ---------- N5: linear consts ---------- *)

let test_n5_linear_const _ =
  expect_err "N5 linear record const" "LINA-E-LIN06"
    {|validator V { linear record Ticket @0 { id: Int } const FREE: Ticket = Ticket { id: 7 }; datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_err "N5 untyped const infers linear" "LINA-E-LIN06"
    {|validator V { linear record Ticket @0 { id: Int } const FREE = Ticket { id: 7 }; datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_ok "N5 copy const still ok"
    {|const FREE: Int = 7; validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { require(FREE == 7); settle_lovelace(own, datum.beneficiary, 0); return true; } }|}

(* ---------- N6: helper fn purpose sets ---------- *)

let test_n6_fn_purpose _ =
  expect_err "N6 top-level sneak->own_policy from spending" "LINA-E-PURP01"
    {|fn sneak() -> PolicyId { return own_policy(); } validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let p = sneak(); settle_lovelace(own, datum.beneficiary, 0); require(p == p); return true; } }|};
  expect_err "N6 multi-entry helper from spending" "LINA-E-PURP01"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; fn sneak() -> PolicyId { return own_policy(); } spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let p = sneak(); settle_lovelace(own, datum.beneficiary, 0); require(p == p); return true; } minting policy(auth: MintAuth, redeemer: R) -> Bool { let p = sneak(); require(p == p); burn_only(auth); return true; } }|};
  expect_err "N6 transitive sneak via wrapper" "LINA-E-PURP01"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; fn sneak() -> PolicyId { return own_policy(); } fn wrapper() -> PolicyId { return sneak(); } spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let p = wrapper(); settle_lovelace(own, datum.beneficiary, 0); require(p == p); return true; } }|};
  expect_err "N6 tx.own_policy helper from spending" "LINA-E-PURP01"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; fn sneak() -> PolicyId { return tx.own_policy(); } spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let p = sneak(); settle_lovelace(own, datum.beneficiary, 0); require(p == p); return true; } }|};
  (* positive control: minting caller may use the minting helper *)
  expect_ok "N6 minting caller ok"
    {|validator V { redeemer opaque R; fn sneak() -> PolicyId { return own_policy(); } minting policy(auth: MintAuth, redeemer: R) -> Bool { let p = sneak(); require(p == p); burn_only(auth); return true; } }|};
  (* positive control: spending helper used from spending *)
  expect_ok "N6 spending helper ok"
    {|validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; fn spend0(a: OwnInput, h: Pkh) -> Bool { settle_lovelace(a, h, 0); return true; } spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { return spend0(own, datum.beneficiary); } }|}

(* ---------- N7(5): bare tx.mint ---------- *)

let test_n7_tx_mint _ =
  expect_err "N7 bare let m = tx.mint" "LINA-E-TYPE01"
    (spend {| let m = tx.mint; settle_lovelace(own, datum.beneficiary, 0); return true; |});
  expect_ok "N7 for x in tx.mint"
    (spend {| let mut n = 0; for x in tx.mint { n := n + 1; } require(n == 0); settle_lovelace(own, datum.beneficiary, 0); return true; |})

(* ---------- N8: sequential partial-return ifs stay linear ---------- *)

let test_n8_partial_return_linear _ =
  let ifs =
    String.concat "\n"
      (List.init 18 (fun _ ->
           "    if x > 0 { if false { return false; } }"))
  in
  let src =
    "validator V { datum record D @0 { beneficiary: Pkh } redeemer opaque R; "
    ^ "fn guarded(x: Int) -> Bool {\n" ^ ifs
    ^ "\n    return true; } "
    ^ "spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let ok = guarded(1); require(ok); settle_lovelace(own, datum.beneficiary, 0); return true; } }"
  in
  let t0 = Unix.gettimeofday () in
  (match L.program_of_source ~path:"n8.lina" src with
   | Ok _ -> ()
   | Error ds ->
       assert_failure ("N8: " ^ String.concat "; " (List.map D.to_string ds)));
  let dt = Unix.gettimeofday () -. t0 in
  assert_bool
    (Printf.sprintf "N8: 18 partial-return ifs took %.3fs (must stay linear, < 5s)" dt)
    (dt < 5.0)

(* ---------- N9: empty record literal / destructure / origins ---------- *)

let test_n9_empty_and_origin _ =
  expect_ok "N9 empty record literal + destructure"
    {|validator V { record Empty @0 { } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { let e = Empty {}; let Empty {} = e; settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  assert_bool "N9 origin parser"
    (L.Ast.origin_of_code "LINA-E-PARSE" = D.Parser);
  assert_bool "N9 origin domain"
    (L.Ast.origin_of_code "LINA-E-PURP01" = D.Domain);
  assert_bool "N9 origin typing"
    (L.Ast.origin_of_code "LINA-E-LIN01" = D.Typing)

let includes_str hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    if i + n > h then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  go 0


(* ---------- N11: redundant paid_to check removed ---------- *)

let test_n11_payout_trim _ =
  let text = read_file (Filename.concat root "examples/hydra_doom/payout_invariants.lina") in
  assert_bool "N11 redundant paid_to require removed"
    (not (includes_str text "paid_to(winner_pkh) >= winner_payout"));
  assert_bool "N11 settle primitive retained"
    (includes_str text "settle_lovelace(own, winner_pkh, winner_payout);")


(* Wave 4B 1b: a script parameter sharing a name with an entry
   (or fn/invariant) parameter must be rejected at typecheck. The
   checker bound entry params over script params while lowering
   resolved the script param first — an audit-fake shadowing gap. *)
let test_wave4b_script_param_shadow _ =
  expect_err "script param shadows datum" "LINA-E-TYPE01"
    {|validator V { params { datum: Int } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_err "script param shadows redeemer" "LINA-E-TYPE01"
    {|validator V { params { redeemer: Int } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_err "script param shadows own" "LINA-E-TYPE01"
    {|validator V { params { own: Int } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_err "script param shadows fn param" "LINA-E-TYPE01"
    {|validator V { params { amount: Int } datum record D @0 { beneficiary: Pkh } redeemer opaque R; fn probe(amount: Int) -> Bool { return amount >= 0; } spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { require(probe(0)); settle_lovelace(own, datum.beneficiary, 0); return true; } }|};
  expect_ok "distinct script param names accepted"
    {|validator V { params { min_amount: Int } datum record D @0 { beneficiary: Pkh } redeemer opaque R; spending validate(own: OwnInput, datum: D, redeemer: R) -> Bool { require(min_amount >= 0); settle_lovelace(own, datum.beneficiary, 0); return true; } }|}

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
    "C1 shadowing" >:: test_c1_shadowing;
    "C2 borrows" >:: test_c2_borrows;
    "C3 holes" >:: test_c3_holes;
    "H1 reject" >:: test_h1_reject;
    "H3/H4 no crash + expr-if" >:: test_h3_no_crash;
    "M3 parser/consts" >:: test_m3_parser_consts;
    "H2 lowering ok" >:: test_h2_lowering_ok;
    "N1 Data forgery" >:: test_n1_data_forgery;
    "N2 borrow escape" >:: test_n2_borrow_escape;
    "N3 expr-if return" >:: test_n3_expr_if_return;
    "R1 expr-if outer assign" >:: test_r1_expr_if_assign;
    "N5 linear const" >:: test_n5_linear_const;
    "N6 fn purpose" >:: test_n6_fn_purpose;
    "N7 tx.mint" >:: test_n7_tx_mint;
    "N8 partial-return linear" >:: test_n8_partial_return_linear;
    "N9 empty record/origin" >:: test_n9_empty_and_origin;
    "N11 payout trim" >:: test_n11_payout_trim;
    "W4B script-param shadow" >:: test_wave4b_script_param_shadow;
  ]

let () = run_test_tt_main suite
