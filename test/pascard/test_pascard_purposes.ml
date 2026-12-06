(** Wave 2a — all six Plutus V3 purposes through PasCard source.

    For each purpose the example program is compiled at -O3 and at -O1 with
    debug labels and run under pluc: the matching ScriptInfo accepts, each
    of the other five purposes' ScriptInfo rejects at the purpose gate
    ("cir: wrong purpose"), and the body's own checks reject the
    discriminating negatives. *)

open OUnit2
open Pas_test_support

let example name = read_file ("../../examples/pascard/" ^ name ^ ".pascard")

let ex_filename name = name ^ ".pascard"

let progs_of name =
  let src = example name in
  progs ~filename:(ex_filename name) src

let site name needle =
  Printf.sprintf "cir: require failed @%s:%d" (ex_filename name)
    (line_of (example name) needle)

(* ScriptInfo per purpose (Plutus V3 tags 0..5). *)
let si_minting = uC 0 [ uB policy_b ]
let si_spending = scriptinfo_spending spent_ref (uI 0)
let si_rewarding cred = uC 2 [ cred ]
let si_certifying = uC 3 [ uI 0; uC 0 [] ]
let si_voting voter = uC 4 [ voter ]
let si_proposing = uC 5 [ uI 0; uC 0 [] ]

let key28 c = Bytes.make 28 c
let cred_pkh pkh = uC 0 [ uB pkh ]
let cred_script h = uC 1 [ uB h ]

let ctx ?wdrl ?mint ?(sigs = []) ?(range = interval (bound neginf true) (bound posinf true))
    scriptinfo =
  ctx_of ?wdrl ?mint ~inputs:[ spent_input ] ~outputs:[] ~range ~sigs
    ~redeemer:(uI 0) ~scriptinfo ()

(** Every purpose other than [own] rejects at the purpose gate. *)
let wrong_purposes own =
  List.filter (fun (name, _) -> name <> own)
    [
      ("spending", si_spending);
      ("minting", si_minting);
      ("rewarding", si_rewarding (cred_pkh (key28 'r')));
      ("certifying", si_certifying);
      ("voting", si_voting (uC 1 [ cred_pkh (key28 'v') ]));
      ("proposing", si_proposing);
    ]

let check_wrong_purposes ~own p ~sigs =
  List.iter
    (fun (name, si) ->
      check_reject ~expect:"cir: wrong purpose"
        ~label:(own ^ "-ctx-with-" ^ name ^ "-scriptinfo")
        p (ctx ~sigs si))
    (wrong_purposes own)

(* ---------------------------- SPENDING ---------------------------- *)

let ben = Bytes.of_string "\x07\x0a\xaa\xd3\x64\xe0\xaa\x33\xe3\xfd\x51\x81\x6c\xcb\x04\xf9\x16\x24\x89\x06\x4a\x9e\x37\x8e\xa5\xaf\xcb\xf3"

let test_spending _ =
  let p = progs_of "shared_signer" in
  check_accept ~label:"spending-signed" p (ctx ~sigs:[ ben ] si_spending);
  check_reject ~label:"spending-unsigned"
    ~expect:(site "shared_signer" "require(SignedBy")
    p (ctx ~sigs:[] si_spending);
  check_wrong_purposes ~own:"spending" p ~sigs:[ ben ]

(* ----------------------------- MINTING ---------------------------- *)

let authority_txid = Bytes.make 32 '\x11'

let auth_input idx =
  uC 0
    [
      uC 0 [ uB authority_txid; uI idx ];
      txout (addr_pkh (key28 'w')) 5 [] None;
    ]

let mint_ctx ?(mint = U.Map []) ~inputs si =
  ctx_of ~mint ~inputs ~outputs:[] ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs:[] ~redeemer:(uI 0) ~scriptinfo:si ()

let test_minting _ =
  let p = progs_of "purpose_minting" in
  let site = site "purpose_minting" "require(AuthoritySpent" in
  check_accept ~label:"minting-authority-spent" p
    (mint_ctx ~inputs:[ spent_input; auth_input 0 ] si_minting);
  check_reject ~expect:site ~label:"minting-authority-missing" p
    (mint_ctx ~inputs:[ spent_input ] si_minting);
  check_reject ~expect:site ~label:"minting-authority-wrong-index" p
    (mint_ctx ~inputs:[ spent_input; auth_input 1 ] si_minting);
  check_reject ~expect:site ~label:"minting-authority-no-inputs" p
    (mint_ctx ~inputs:[] si_minting);
  check_wrong_purposes ~own:"minting" p ~sigs:[]

(** [MintsExactlyOne] / [Tx.Mint] read the flattened mint through the
    backend's [TxMintFlattened] collection. That collection is broken in
    [Cardano_ir_lower.bind_mint_flat] (the outer walk refers to [inner_loopv],
    which is bound after it: a free CPS variable), so every program that
    reads the mint fails with [BE-CPS-WF]. This pin documents the defect: it
    expects exactly that backend failure, and when the backend is fixed it
    flips to the semantic battery below (which then must pass). *)
let mint_one_src =
  {|program MintOne;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mnt: PlutusV3.MintingScript;
begin
  Mnt := ctx.ScriptInfo as PlutusV3.MintingScript;
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.
|}

let mint_of entries =
  U.Map
    (List.map
       (fun (pol, toks) ->
         (uB pol, U.Map (List.map (fun (t, q) -> (uB t, uI q)) toks)))
       entries)

let test_mint_flattened_pin _ =
  let out = Pascard.compile_source_with ~filename:"mint_one.pascard" mint_one_src in
  match out.Cabol_backend.Compile.artifacts with
  | None ->
      let text = diag_text out.Cabol_backend.Compile.diagnostics in
      assert_bool ("expected the known backend defect, got: " ^ text)
        (includes text "BE-CPS-WF" && includes text "cir_inner_")
  | Some a ->
      (* Backend fixed: the program must now behave. *)
      let p =
        {
          plain = a.Cabol_backend.Backend_artifacts.uplc_text;
          dbg = compile_text ~debug_labels:true ~filename:"mint_one.pascard" O.O1 mint_one_src;
        }
      in
      let ctx_m mint = mint_ctx ~mint ~inputs:[ spent_input ] si_minting in
      check_accept ~label:"mint-exactly-one" p
        (ctx_m (mint_of [ (policy_b, [ (token_b, 1) ]) ]));
      check_accept ~label:"mint-one-plus-foreign" p
        (ctx_m
           (mint_of
              [ (policy_b, [ (token_b, 1) ]); (key28 'z', [ (token_b, 5) ]) ]));
      check_reject ~label:"mint-quantity-two" p
        (ctx_m (mint_of [ (policy_b, [ (token_b, 2) ]) ]));
      check_reject ~label:"mint-two-tokens" p
        (ctx_m
           (mint_of [ (policy_b, [ (token_b, 1); (Bytes.of_string "B", 1) ]) ]));
      check_reject ~label:"mint-nothing" p (ctx_m (mint_of []))

(* ---------------------------- REWARDING --------------------------- *)

let test_rewarding _ =
  let p = progs_of "purpose_rewarding" in
  let target = key28 'r' in
  let wd amt = [ (cred_pkh target, uI amt) ] in
  check_accept ~label:"rewarding-ok" p
    (ctx ~wdrl:(wd 2_000_000) (si_rewarding (cred_pkh target)));
  check_reject
    ~expect:(site "purpose_rewarding" "require(RewardCredIs")
    ~label:"rewarding-other-credential" p
    (ctx ~wdrl:(wd 2_000_000) (si_rewarding (cred_pkh (key28 'x'))));
  check_reject
    ~expect:(site "purpose_rewarding" "require(RewardCredIs")
    ~label:"rewarding-script-credential" p
    (ctx ~wdrl:(wd 2_000_000) (si_rewarding (cred_script target)));
  check_reject
    ~expect:(site "purpose_rewarding" "require(WithdrawsAtLeast")
    ~label:"rewarding-small-withdrawal" p
    (ctx ~wdrl:(wd 1_999_999) (si_rewarding (cred_pkh target)));
  check_wrong_purposes ~own:"rewarding" p ~sigs:[]

(* --------------------------- CERTIFYING --------------------------- *)

let test_certifying _ =
  let p = progs_of "purpose_certifying" in
  let target = key28 'c' in
  check_accept ~label:"certifying-signed" p (ctx ~sigs:[ target ] si_certifying);
  check_reject
    ~expect:(site "purpose_certifying" "require(SignedBy")
    ~label:"certifying-unsigned" p (ctx ~sigs:[] si_certifying);
  check_wrong_purposes ~own:"certifying" p ~sigs:[ target ]

(* ------------------------------ VOTING ---------------------------- *)

let test_voting _ =
  let p = progs_of "purpose_voting" in
  let target = key28 'v' in
  let drep c = uC 1 [ c ] in
  check_accept ~label:"voting-drep-key" p
    (ctx (si_voting (drep (cred_pkh target))));
  let reject label voter =
    check_reject ~label p (ctx (si_voting voter))
  in
  reject "voting-drep-other-key" (drep (cred_pkh (key28 'x')));
  reject "voting-drep-script-credential" (drep (cred_script target));
  reject "voting-committee" (uC 0 [ cred_pkh target ]);
  reject "voting-stake-pool" (uC 2 [ uB target ]);
  check_reject ~expect:"cir: bad variant shape" ~label:"voting-bad-voter-tag" p
    (ctx (si_voting (uC 3 [ cred_pkh target ])));
  check_wrong_purposes ~own:"voting" p ~sigs:[]

(* ----------------------------- PROPOSING -------------------------- *)

let test_proposing _ =
  let p = progs_of "purpose_proposing" in
  let target = key28 'p' in
  check_accept ~label:"proposing-signed" p (ctx ~sigs:[ target ] si_proposing);
  check_reject
    ~expect:(site "purpose_proposing" "require(SignedBy")
    ~label:"proposing-unsigned" p (ctx ~sigs:[] si_proposing);
  check_wrong_purposes ~own:"proposing" p ~sigs:[ target ]

(** The six example programs compile with the right purpose and no error. *)
let test_all_compile _ =
  List.iter
    (fun name ->
      let ds = Pascard.check_source ~filename:(ex_filename name) (example name) in
      assert_bool (name ^ ": " ^ diag_text ds)
        (not (D.has_error ds)))
    [
      "shared_signer"; "purpose_minting"; "purpose_rewarding";
      "purpose_certifying"; "purpose_voting"; "purpose_proposing";
    ]

let suite =
  "pascard_purposes"
  >::: [
         "compile" >:: test_all_compile;
         "spending" >:: test_spending;
         "minting" >:: test_minting;
         "mint-flattened-pin" >:: test_mint_flattened_pin;
         "rewarding" >:: test_rewarding;
         "certifying" >:: test_certifying;
         "voting" >:: test_voting;
         "proposing" >:: test_proposing;
       ]

let () = run_test_tt_main suite
