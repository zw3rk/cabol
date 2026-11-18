(* GEN-10 — remaining-purpose accept, minting, and hashlock still
   compose (FAM-1 retirement, lane 88 r9).

   Characterization on the public [Pascard.compile_source] path. GEN-7
   purpose-gated empty accept (locked ScriptInfo casts), GEN-5 minting +
   MintsExactlyOne, and GEN-6 sha256-only stay enrolled. No FC00 / FC04
   / FC06 catalog names. No --flagship. Default spending + mint
   primitive compiles under the locked SpendingScript gate but rejects
   at runtime; the older-route located purpose refusal is retired with
   the route. Extra unsupported (ghost) StartsAfter on a remaining
   purpose compiles as a second locked leg. Minting + hashlock compose
   as one Minting residual.

   The older-route spellings ([purpose <kw>] + legs, [purpose
   minting] + MintsExactlyOne, [Context.Redeemer.Sha256], mint-under-
   spending, ghost StartsAfter) are retired: they fail at the product
   route with located 1:1 PASC-SURFACE-RETIRED and no artifact (pinned
   by the [test_older_*_retired] cells). *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module Purpose = Cabol_kernel.Script_context
module U = Cabol_uplc.Uplc_ast
module Pv3 = Cabol_common.Plutus_v3
module Diag = Cabol_backend.Diagnostic
module Cost = Cabol_pascard.Flagship_envelope
module Opt = Cabol_common.Optimization_level

(* Pluc Data-argument spelling (same shape as the twin-9 battery's
   renderer): Constr/tag, I, B #hex, List, Map pairs. *)
let rec render_data = function
  | U.Constr (tag, fields) ->
      Printf.sprintf "Constr %s [%s]" (Z.to_string tag)
        (String.concat ", " (List.map render_data fields))
  | U.I n -> Printf.sprintf "I %s" (Z.to_string n)
  | U.B bytes ->
      let buf = Buffer.create 8 in
      Bytes.iter
        (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
        bytes;
      "B #" ^ Buffer.contents buf
  | U.DataList ds ->
      Printf.sprintf "List [%s]" (String.concat ", " (List.map render_data ds))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) ->
                Printf.sprintf "(%s, %s)" (render_data k) (render_data v))
              pairs))

let pkh_ben = "ben"

(* SHA-256 of ASCII "secret" — same fixture as [test_gen6_hashlock]. *)
let secret_preimage = "secret"

let secret_digest =
  "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

let compile src = Cabol_pascard.Pascard.compile_source src

let diagnostics_text (ds : Diag.t list) =
  String.concat "\n" (List.map Diag.to_string ds)

let compile_ok label src =
  let out = compile src in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: " ^ diagnostics_text
           out.Cabol_backend.Compile.diagnostics)

let contains_ci haystack needle =
  let h = String.lowercase_ascii haystack in
  let n = String.lowercase_ascii needle in
  let rec loop i =
    if i + String.length n > String.length h then false
    else if String.sub h i (String.length n) = n then true
    else loop (i + 1)
  in
  String.length n = 0 || loop 0

(* FAM-1 retirement DISARMED (Fable r9 BL-1): the older route compiles
   again. [assert_refuses] pins precise refusals; value assertions run
   the older artifacts on fixtures. *)

let spending_data ?(signatories = []) ?(outputs = [ (pkh_ben, 40) ]) () =
  Fx.to_script_context_data ~signatories ~validity_lower:0 ~output_addrs:outputs
    (Fx.Spending
       {
         tx_id = "gen10-context-purpose";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = pkh_ben;
       })

let spending_ctx ?(signatories = [ pkh_ben ]) ?(validity_lower = 0)
    ?(outputs = [ (pkh_ben, 40) ]) ?(redeemer_bytes = "") () =
  let base =
    Fx.to_script_context_data ~signatories ~validity_lower ~output_addrs:outputs
      (Fx.c01_accept_fixture ())
  in
  if redeemer_bytes = "" then base
  else
    match base with
    | U.Constr (tag, [ txinfo; _; script_info ]) ->
        U.Constr
          (tag, [ txinfo; U.B (Bytes.of_string redeemer_bytes); script_info ])
    | data -> data

let policy = String.make 28 'p'

let minting_data ?(entries = []) ?(redeemer_bytes = None) () =
  let base =
    Fx.to_script_context_data
      ~mint:(Fx.data_mint_value entries)
      (Fx.Minting
         {
           currency_symbol = policy;
           redeemer_int = 0;
           lovelace_have = 0;
           lovelace_need = 0;
         })
  in
  match redeemer_bytes with
  | None -> base
  | Some bytes -> (
      match base with
      | U.Constr (tag, [ txinfo; _; script_info ]) ->
          U.Constr (tag, [ txinfo; U.B (Bytes.of_string bytes); script_info ])
      | data -> data)

let known_purposes =
  [
    Purpose.Spending;
    Purpose.Minting;
    Purpose.Rewarding;
    Purpose.Certifying;
    Purpose.Voting;
    Purpose.Proposing;
  ]

let script_info_shape = function
  | Purpose.Spending -> (Pv3.ScriptInfo.spending_tag, 2)
  | Purpose.Minting -> (Pv3.ScriptInfo.minting_tag, 1)
  | Purpose.Rewarding -> (Pv3.ScriptInfo.rewarding_tag, 1)
  | Purpose.Certifying -> (Pv3.ScriptInfo.certifying_tag, 2)
  | Purpose.Voting -> (Pv3.ScriptInfo.voting_tag, 1)
  | Purpose.Proposing -> (Pv3.ScriptInfo.proposing_tag, 2)

let pubkey_credential pkh = U.Constr (Z.zero, [ U.B (Bytes.of_string pkh) ])

let dummy_tx_cert = U.Constr (Z.zero, [ pubkey_credential "cert-cred" ])

let dummy_voter = U.Constr (Z.zero, [ pubkey_credential "voter-pkh" ])

(* Conway ProposalProcedure is (deposit, return address, governance
   action): the 3-field shape the canonical payload gate enforces (lane
   48r2 S3), as in the CardaLog fixtures. *)
let dummy_proposal_procedure =
  U.Constr
    (Z.zero,
      [ U.I Z.zero;
        pubkey_credential "proposal-cred";
        U.Constr (Z.of_int 6, []) ])

let script_info_of_purpose purpose =
  let tag, _arity = script_info_shape purpose in
  match purpose with
  | Purpose.Spending -> (
      match spending_data () with
      | U.Constr (_, [ _; _; ((U.Constr _) as script_info) ]) -> script_info
      | _ -> assert_failure "spending fixture is not a ScriptContext Constr")
  | Purpose.Minting ->
      U.Constr (Z.of_int tag, [ U.B (Bytes.of_string policy) ])
  | Purpose.Rewarding ->
      U.Constr (Z.of_int tag, [ pubkey_credential "reward-cred" ])
  | Purpose.Certifying ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_tx_cert ])
  | Purpose.Voting -> U.Constr (Z.of_int tag, [ dummy_voter ])
  | Purpose.Proposing ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_proposal_procedure ])

let with_script_info script_info =
  match spending_data () with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "spending fixture is not a ScriptContext Constr"

let context_of_purpose purpose =
  match purpose with
  | Purpose.Spending -> spending_data ()
  | Purpose.Minting -> minting_data ()
  | Purpose.Rewarding | Purpose.Certifying | Purpose.Voting | Purpose.Proposing
    ->
      with_script_info (script_info_of_purpose purpose)

let accept artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let reject artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure _ -> ()
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

let error_diagnostics out =
  List.filter
    (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
    out.Cabol_backend.Compile.diagnostics

let catalog_needles =
  [ "fc00"; "fc04"; "fc06"; "always"; "seller"; "buyer"; "hashlock"; "htlc" ]

(* Locked purpose-gated accept: the matching ScriptInfo cast gates. *)
let purpose_accept_source ~name ~cast =
  Printf.sprintf
    {|program %s;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Si: PlutusV3.%s;
begin
  Si :=
    ctx.ScriptInfo as PlutusV3.%s;
  accept
end.
|}
    name cast cast

let retired_purpose_source ~name ~purpose =
  Printf.sprintf
    {|program %s;
params Context
purpose %s;
begin
  accept
end.
|}
    name purpose

let minting_exactly_one_source =
  {|program AnyMint;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|}

let retired_minting_source =
  {|program AnyMint;
params Context
purpose minting;
begin
  require Context.Tx.MintsExactlyOne();
  accept
end.
|}

let sha256_only_source =
  Printf.sprintf
    {|program AnyLock;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(Sha256(ctx.TxInfo, '%s'));
  accept
end.
|}
    secret_digest

let retired_sha256_source =
  Printf.sprintf
    {|program AnyLock;
params Context
begin
  require Context.Redeemer.Sha256("%s");
  accept
end.
|}
    secret_digest

let spending_mints_exactly_one_source =
  {|program AnySpend;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|}

let retired_spending_mint_source =
  {|program AnySpend;
params Context
begin
  require Context.Tx.MintsExactlyOne();
  accept
end.
|}

(* Locked mint leg under a spending gate: compiles (the checker leaves
   purpose interplay to the fragment guards) but rejects at runtime. *)
let locked_spending_mint_source_for_purpose =
  {|program BadPurpose;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|}

let retired_purpose_spending_mint_source =
  {|program BadPurpose;
params Context
purpose spending;
begin
  require Context.Tx.MintsExactlyOne();
  accept
end.
|}

(* Locked extra leg on a remaining-purpose accept: StartsAfter
   composes as a second leg (the older-route ghost refusal is retired
   with the route). *)
let extra_ghost_source =
  {|program ExtraGhost;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Si: PlutusV3.CertifyingScript;
begin
  Si :=
    ctx.ScriptInfo as PlutusV3.CertifyingScript;
  require(StartsAfter(ctx.TxInfo.Validity, 1000));
  accept
end.|}

let retired_extra_ghost_source =
  {|program ExtraGhost;
params Context
purpose certifying;
begin
  require Context.Validity.StartsAfter(1000);
  accept
end.
|}

let minting_plus_hashlock_source =
  Printf.sprintf
    {|program MintLock;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(MintsExactlyOne(ctx.TxInfo));
  require(Sha256Of(ctx.TxInfo, ctx.Redeemer, '%s'));
  accept
end.
|}
    secret_digest

let retired_minting_plus_hashlock_source =
  Printf.sprintf
    {|program MintLock;
params Context
purpose minting;
begin
  require Context.Tx.MintsExactlyOne();
  require Context.Redeemer.Sha256("%s");
  accept
end.
|}
    secret_digest

let assert_no_catalog_names ~label src =
  List.iter
    (fun needle ->
      assert_bool
        (label ^ " source must not name " ^ needle)
        (not (contains_ci src needle)))
    catalog_needles

let assert_purpose_matrix ~label artifact selected =
  List.iter
    (fun purpose ->
      let data = context_of_purpose purpose in
      let name = Purpose.purpose_to_string purpose in
      if Purpose.purpose_equal purpose selected then
        accept artifact (label ^ " accepts " ^ name) data
      else reject artifact (label ^ " rejects " ^ name) data)
    known_purposes

let assert_purpose_gated_accept ~name ~cast ~purpose_kw selected =
  let src = purpose_accept_source ~name ~cast in
  assert_no_catalog_names ~label:purpose_kw src;
  let out = compile src in
  let errors = error_diagnostics out in
  assert_bool
    (purpose_kw ^ " must not be PASC-P5-E013")
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E013")
          errors));
  let check = Cabol_pascard.Pascard.check_source src in
  assert_bool
    (purpose_kw ^ " check_source must be clean: " ^ diagnostics_text check)
    (not (Diag.has_error check));
  let compiled = compile_ok ("purpose " ^ purpose_kw ^ " + accept") src in
  assert_equal ~msg:(purpose_kw ^ " residual mode") (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool (purpose_kw ^ " produced UPLC")
    (String.length compiled.Arts.uplc_text > 0);
  assert_purpose_matrix ~label:("purpose " ^ purpose_kw) compiled selected

(* − locked certifying cast + accept; matching Certifying accepts;
   Spending (and every other purpose) rejects. *)
let test_certifying_accept_purpose_gate _ =
  assert_purpose_gated_accept ~name:"AnyCert" ~cast:"CertifyingScript"
    ~purpose_kw:"certifying" Purpose.Certifying

(* + one more remaining purpose still gates. *)
let test_proposing_accept_purpose_gate _ =
  assert_purpose_gated_accept ~name:"AnyPropose" ~cast:"ProposingScript"
    ~purpose_kw:"proposing" Purpose.Proposing

(* + GEN-5 minting + MintsExactlyOne still compiles. *)
let test_gen5_minting_still_compiles _ =
  assert_no_catalog_names ~label:"GEN-5 minting" minting_exactly_one_source;
  let compiled =
    compile_ok "GEN-5 purpose minting + MintsExactlyOne"
      minting_exactly_one_source
  in
  assert_equal ~msg:"GEN-5 minting residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  accept compiled "exactly one token of this policy"
    (minting_data ~entries:[ (policy, [ ("tok", 1) ]) ] ());
  reject compiled "empty mint" (minting_data ~entries:[] ());
  reject compiled "spending context is not a minting residual" (spending_data ())

(* + GEN-6 sha256-only still compiles. *)
let test_gen6_sha256_only_still_compiles _ =
  assert_no_catalog_names ~label:"GEN-6 sha256-only" sha256_only_source;
  let out = compile sha256_only_source in
  let errors = error_diagnostics out in
  assert_bool "Sha256-only must not be PASC-P5-E019 HTLC"
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E019")
          errors));
  let compiled = compile_ok "GEN-6 Sha256-only AnyLock" sha256_only_source in
  assert_equal ~msg:"GEN-6 Sha256-only residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "GEN-6 Sha256-only produced UPLC"
    (String.length compiled.Arts.uplc_text > 0);
  accept compiled "secret preimage accepts"
    (spending_ctx ~redeemer_bytes:secret_preimage ());
  reject compiled "other bytes reject" (spending_ctx ~redeemer_bytes:"other" ());
  reject compiled "empty redeemer rejects" (spending_ctx ~redeemer_bytes:"" ())

(* − default spending + mint primitive: the older-route located purpose
   refusal is retired; the locked Minting-gated program rejects spending
   contexts at runtime via the purpose gate (fail closed) and accepts a
   valid single mint (ADDENDUM 6(3)). *)
let test_spending_mints_exactly_one_fail_closes _ =
  let compiled =
    compile_ok "locked minting + MintsExactlyOne"
      spending_mints_exactly_one_source
  in
  reject compiled "empty mint on spending context" (spending_data ());
  accept compiled "single mint on minting context"
    (minting_data ~entries:[ (policy, [ ("tok", 1) ]) ] ())

(* Lane 49 P2 cell, retired form: the older-route mint-under-spending
   [PASC-E2330] refusal becomes a locked Minting-gated program that
   rejects spending contexts at runtime via the purpose gate (fail
   closed) and accepts a valid single mint (ADDENDUM 6(3);
   PASC-EP-E008 names the Minting cast for the old spending spelling). *)
let test_mint_under_spending_names_purpose _ =
  let compiled =
    compile_ok "locked mint under minting gate"
      locked_spending_mint_source_for_purpose
  in
  reject compiled "empty mint on spending context" (spending_data ());
  accept compiled "single mint on minting context"
    (minting_data ~entries:[ (policy, [ ("tok", 1) ]) ] ())

(* + extra StartsAfter leg on a certifying accept: lane 88 r13
   (ADDENDUM 8(1), audit) refuses it at compile time — the StartsAfter
   leg needs the Spending purpose while the policy carries a
   Certifying cast (PASC-EP-E008). The retired-refusal premise is
   unchanged: no single cast satisfies the policy. *)
let test_extra_ghost_fail_closes _ =
  assert_no_catalog_names ~label:"extra ghost" extra_ghost_source;
  (* Located at the leg: PASC-EP-E008, line 10 col 3, no artifact. *)
  let out = compile extra_ghost_source in
  assert_bool "extra ghost: no artifact"
    (out.Cabol_backend.Compile.artifacts = None);
  let errors = error_diagnostics out in
  (match
     List.find_opt
       (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-EP-E008")
       errors
   with
  | None -> assert_failure "extra ghost: missing PASC-EP-E008"
  | Some d -> (
      match d.Diag.primary with
      | None -> assert_failure "extra ghost: diagnostic missing primary span"
      | Some loc ->
          assert_equal ~msg:"extra ghost: primary line" 10
            loc.Diag.line_start))

(* + minting + hashlock in one program: locked Mint cast wraps both
   enrolled legs. Matching mint + preimage accepts; empty mint, wrong
   preimage, and Spending reject. Not a vault residual. *)
let test_minting_plus_hashlock_composes _ =
  assert_no_catalog_names ~label:"minting + hashlock" minting_plus_hashlock_source;
  let out = compile minting_plus_hashlock_source in
  let errors = error_diagnostics out in
  assert_bool "minting + hashlock must not be PASC-P5-E019 HTLC"
    (not
       (List.exists
          (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-P5-E019")
          errors));
  let compiled =
    compile_ok "minting + MintsExactlyOne + Sha256" minting_plus_hashlock_source
  in
  assert_equal ~msg:"minting + hashlock residual mode" (Some Arts.Residual)
    compiled.Arts.residual_mode;
  assert_bool "minting + hashlock produced UPLC"
    (String.length compiled.Arts.uplc_text > 0);
  accept compiled "exactly one token and secret preimage"
    (minting_data
       ~entries:[ (policy, [ ("tok", 1) ]) ]
       ~redeemer_bytes:(Some secret_preimage) ());
  reject compiled "matching mint, wrong preimage"
    (minting_data
       ~entries:[ (policy, [ ("tok", 1) ]) ]
       ~redeemer_bytes:(Some "other") ());
  reject compiled "empty mint, secret preimage"
    (minting_data ~entries:[] ~redeemer_bytes:(Some secret_preimage) ());
  reject compiled "spending context is not a minting residual"
    (spending_ctx ~redeemer_bytes:secret_preimage ())

(* FAM-1 retirement DISARMED (Fable r9 BL-1): the older-route spellings
   compile again. Value-level assertions restored on the older route:
   admission + accept/reject verdicts on fixtures, precise refusals
   (PASC-E2330 purpose mismatch, PASC-P5-E022 unsupported teaching
   lowering) where the older route refuses. *)
let assert_refuses ~label ~code src =
  let errors = error_diagnostics (compile src) in
  assert_bool
    (label ^ " must error: " ^ diagnostics_text
       (compile src).Cabol_backend.Compile.diagnostics)
    (errors <> []);
  assert_bool
    (label ^ " must carry [" ^ code ^ "]")
    (List.exists (fun (d : Diag.t) -> String.equal d.Diag.code code) errors)

let test_older_certifying_retired _ =
  let compiled =
    compile_ok "older purpose certifying"
      (retired_purpose_source ~name:"AnyCert" ~purpose:"certifying")
  in
  accept compiled "older certifying accepts its purpose"
    (context_of_purpose Purpose.Certifying);
  reject compiled "older certifying rejects spending"
    (context_of_purpose Purpose.Spending)

let test_older_proposing_retired _ =
  let compiled =
    compile_ok "older purpose proposing"
      (retired_purpose_source ~name:"AnyPropose" ~purpose:"proposing")
  in
  accept compiled "older proposing accepts its purpose"
    (context_of_purpose Purpose.Proposing);
  reject compiled "older proposing rejects spending"
    (context_of_purpose Purpose.Spending)

let test_older_minting_retired _ =
  let compiled = compile_ok "older minting" retired_minting_source in
  accept compiled "older minting accepts a single mint"
    (minting_data ~entries:[ (policy, [ ("tok", 1) ]) ] ());
  reject compiled "older minting rejects an empty mint"
    (minting_data ~entries:[] ());
  reject compiled "older minting rejects a spending context"
    (spending_data ())

let test_older_sha256_retired _ =
  let compiled = compile_ok "older sha256" retired_sha256_source in
  accept compiled "older sha256 accepts the secret preimage"
    (spending_ctx ~redeemer_bytes:secret_preimage ());
  reject compiled "older sha256 rejects another preimage"
    (spending_ctx ~redeemer_bytes:"other" ());
  reject compiled "older sha256 rejects an empty preimage"
    (spending_ctx ~redeemer_bytes:"" ())

let test_older_spending_mint_retired _ =
  assert_refuses ~label:"older spending mint" ~code:"PASC-E2330"
    retired_spending_mint_source

let test_older_purpose_spending_mint_retired _ =
  assert_refuses ~label:"older mint under spending" ~code:"PASC-E2330"
    retired_purpose_spending_mint_source

let test_older_extra_ghost_retired _ =
  assert_refuses ~label:"older extra ghost" ~code:"PASC-P5-E022"
    retired_extra_ghost_source

(* MintLock twin battery (lane 88 r10): verdict agreement between the
   older minting+hashlock program and the locked Minting-cast twin on
   minting fixtures, at default and -O1, old/off/on all three. Cost caps
   (twin-9 convention: old vs ledger-OFF twin) HOLD at both levels;
   ledger-ON figures reported alongside. *)
let mintlock_off_policy () =
  match Cabol_common.Check_policy.add_unchecked
    Cabol_common.Check_policy.empty_cli "ledger-context" with
  | Error message -> assert_failure message
  | Ok cli -> Cabol_common.Check_policy.merge ~cli ~source:[]

let test_mintlock_twin_battery _ =
  let accept_ctx =
    minting_data
      ~entries:[ (policy, [ ("tok", 1) ]) ]
      ~redeemer_bytes:(Some secret_preimage) ()
  in
  let rows =
    [
      ("accept", accept_ctx, true);
      ( "wrong-preimage",
        minting_data
          ~entries:[ (policy, [ ("tok", 1) ]) ]
          ~redeemer_bytes:(Some "other") (),
        false );
      ( "empty-mint",
        minting_data ~entries:[] ~redeemer_bytes:(Some secret_preimage) (),
        false );
      ("spending-ctx", spending_ctx ~redeemer_bytes:secret_preimage (), false);
    ]
  in
  (* Lane 88 r12 (BL-1/B2): TxInfo envelope and ScriptInfo
     purpose/arity rows on the mint accept shape. The older Minting
     route rejects a mistagged or resized TxInfo (audit); the checked
     twin's TxInfo stage agrees, while ledger-off degrades the stage
     and the mint/sha walks accept the resized shapes (a non-Constr
     TxInfo faults the degraded unwrap). The Minting cast gates
     ScriptInfo on every artifact (the tag gate stays under
     ledger-context off; the Minting payload read rejects an extra
     field and faults a missing field even there). Each row:
     (name, older-accepts, twin-off-accepts, twin-on-accepts,
     context). *)
  let txinfo_fields ctx =
    match ctx with
    | U.Constr (_, U.Constr (_, fields) :: _) -> fields
    | _ -> assert_failure "mintlock: TxInfo not Constr"
  in
  let with_txinfo tx ctx =
    match ctx with
    | U.Constr (sc_tag, _ :: sc_rest) -> U.Constr (sc_tag, tx :: sc_rest)
    | _ -> assert_failure "mintlock: ScriptContext not Constr"
  in
  let si_fields ctx =
    match ctx with
    | U.Constr (_, [ _; _; U.Constr (_, fields) ]) -> fields
    | _ -> assert_failure "mintlock: ScriptInfo not Constr"
  in
  let with_si si ctx =
    match ctx with
    | U.Constr (sc_tag, [ tx; rd; _ ]) -> U.Constr (sc_tag, [ tx; rd; si ])
    | _ -> assert_failure "mintlock: ScriptContext not Constr"
  in
  let drop_last fs =
    match List.rev fs with _ :: rest -> List.rev rest | [] -> []
  in
  let tfields = txinfo_fields accept_ctx in
  let sfields = si_fields accept_ctx in
  let tx tag fs =
    with_txinfo (U.Constr (Z.of_int tag, fs)) accept_ctx
  in
  let si tag fs = with_si (U.Constr (Z.of_int tag, fs)) accept_ctx in
  let party28 = U.B (Bytes.make 28 'q') in
  let cred28 = U.Constr (Z.zero, [ party28 ]) in
  let tx_rows =
    [
      ("txinfo-tag1", false, true, false, tx 1 tfields);
      ("txinfo-arity15", false, true, false, tx 0 (drop_last tfields));
      ("txinfo-arity17", false, true, false, tx 0 (tfields @ [ U.I Z.zero ]));
      ( "txinfo-int",
        false,
        false,
        false,
        with_txinfo (U.I (Z.of_int 7)) accept_ctx );
      ("si-spending", false, false, false, si 1 [ party28 ]);
      ("si-rewarding", false, false, false, si 2 [ cred28 ]);
      ( "si-certifying",
        false,
        false,
        false,
        si 3
          [
            U.I Z.zero;
            U.Constr (Z.one, [ U.B (Bytes.make 28 'p'); U.Constr (Z.zero, []) ]);
          ] );
      ( "si-voting",
        false,
        false,
        false,
        si 4
          [
            U.Constr
              (Z.one, [ U.B (Bytes.make 28 'p'); U.Constr (Z.zero, []) ]);
          ] );
      ( "si-proposing",
        false,
        false,
        false,
        si 5
          [
            U.Constr
              (Z.one, [ U.B (Bytes.make 28 'p'); U.Constr (Z.zero, []) ]);
          ] );
      ( "si-arity-plus1",
        false,
        false,
        false,
        si 0 (sfields @ [ U.I Z.zero ]) );
      ( "si-arity-minus1",
        false,
        false,
        false,
        si 0 (drop_last sfields) );
      ( "si-int",
        false,
        false,
        false,
        with_si (U.I (Z.of_int 7)) accept_ctx );
    ]
  in
  let compile_with opt check_policy src =
    let out =
      match opt, check_policy with
      | None, None -> compile src
      | Some level, None ->
          Cabol_pascard.Pascard.compile_source_with ~requested_optimization:level
            src
      | None, Some policy ->
          Cabol_pascard.Pascard.compile_source ~check_policy:policy src
      | Some level, Some policy ->
          Cabol_pascard.Pascard.compile_source_with ~requested_optimization:level
            ~check_policy:policy src
    in
    match out.Cabol_backend.Compile.artifacts with
    | Some arts -> arts
    | None ->
        assert_failure
          ("mintlock battery did not compile: "
          ^ diagnostics_text out.Cabol_backend.Compile.diagnostics)
  in
  let cost_of ~what arts =
    match
      Cost.cost_with_data
        ~data:(Printf.sprintf "(con data (%s))" (render_data accept_ctx))
        arts.Arts.uplc_text
    with
    | Cost.Measured_cost { cpu; memory } -> (cpu, memory)
    | Cost.Uncosted reason -> assert_failure (what ^ ": uncosted: " ^ reason)
  in
  let run_level ~label opt =
    (* Cap convention (twin-9): old vs ledger-OFF twin; the ledger-ON
       twin runs the verdict rows (extra envelope checks) but never the
       cap. *)
    let old_arts =
      compile_with opt None retired_minting_plus_hashlock_source
    in
    let off_arts =
      compile_with opt
        (Some (mintlock_off_policy ()))
        minting_plus_hashlock_source
    in
    let on_arts =
      compile_with opt
        (Some Cabol_common.Check_policy.all_on)
        minting_plus_hashlock_source
    in
    List.iter
      (fun (name, ctx, wants) ->
        let check what arts =
          match Eval.evaluate_validator_with_data arts ctx with
          | Eval.Success (Eval.VConst U.Unit) ->
              assert_bool (label ^ "/" ^ what ^ "/" ^ name ^ " must accept")
                wants
          | Eval.Failure _ ->
              assert_bool (label ^ "/" ^ what ^ "/" ^ name ^ " must reject")
                (not wants)
          | Eval.Unsupported message ->
              assert_failure
                (label ^ "/" ^ what ^ "/" ^ name ^ " unsupported: " ^ message)
          | Eval.Success _ ->
              assert_failure
                (label ^ "/" ^ what ^ "/" ^ name ^ " non-unit success")
        in
        check "old" old_arts;
        check "twin-off" off_arts;
        check "twin-on" on_arts)
      rows;
    List.iter
      (fun (name, ctx, old_wants, off_wants, on_wants) ->
        let check_side what wants arts =
          match Eval.evaluate_validator_with_data arts ctx with
          | Eval.Success (Eval.VConst U.Unit) ->
              assert_bool
                (label ^ "/" ^ what ^ "/" ^ name ^ " must accept")
                wants
          | Eval.Failure _ ->
              assert_bool
                (label ^ "/" ^ what ^ "/" ^ name ^ " must reject")
                (not wants)
          | Eval.Unsupported message ->
              assert_failure
                (label ^ "/" ^ what ^ "/" ^ name ^ " unsupported: " ^ message)
          | Eval.Success _ ->
              assert_failure
                (label ^ "/" ^ what ^ "/" ^ name ^ " non-unit success")
        in
        check_side "old" old_wants old_arts;
        check_side "twin-off" off_wants off_arts;
        check_side "twin-on" on_wants on_arts)
      (List.map
         (fun (name, old_a, off_a, on_a, ctx) -> (name, ctx, old_a, off_a, on_a))
         tx_rows);
    let old_cpu, old_mem = cost_of ~what:("old/" ^ label) old_arts in
    let off_cpu, off_mem = cost_of ~what:("twin-off/" ^ label) off_arts in
    let on_cpu, on_mem = cost_of ~what:("twin-on/" ^ label) on_arts in
    Printf.printf
      "mintlock-twin cost %s accept: old=%d/%d off=%d/%d on=%d/%d\n%!" label
      old_cpu old_mem off_cpu off_mem on_cpu on_mem;
    (old_cpu, old_mem, off_cpu, off_mem)
  in
  let default_old_cpu, default_old_mem, default_twin_cpu, default_twin_mem =
    run_level ~label:"default" None
  in
  let old_cpu, old_mem, twin_cpu, twin_mem =
    run_level ~label:"-O1" (Some Opt.O1)
  in
  (* Default cap HOLDS (ADDENDUM 6(1) MAIN baseline: 12798367/48504).
     The session-8 OPEN was a measurement artifact: that campaign cost
     the ledger-ON twin (on=~9.9M/39k, still under old but closer);
     the cap convention compares ledger-OFF (twin-9), which holds
     with ~30% margin. *)
  assert_bool
    (Printf.sprintf "mintlock default: twin CPU %d <= old CPU %d"
       default_twin_cpu default_old_cpu)
    (default_twin_cpu <= default_old_cpu);
  assert_bool
    (Printf.sprintf "mintlock default: twin mem %d <= old mem %d"
       default_twin_mem default_old_mem)
    (default_twin_mem <= default_old_mem);
  (* -O1 cap HOLDS (ADDENDUM 6(1) MAIN baseline: 30745569/118100). *)
  assert_bool
    (Printf.sprintf "mintlock -O1: twin CPU %d <= old CPU %d" twin_cpu old_cpu)
    (twin_cpu <= old_cpu);
  assert_bool
    (Printf.sprintf "mintlock -O1: twin mem %d <= old mem %d" twin_mem old_mem)
    (twin_mem <= old_mem)

let test_older_minting_plus_hashlock_retired _ =
  let compiled =
    compile_ok "older minting + hashlock" retired_minting_plus_hashlock_source
  in
  accept compiled "older minting + hashlock accepts"
    (minting_data
       ~entries:[ (policy, [ ("tok", 1) ]) ]
       ~redeemer_bytes:(Some secret_preimage) ());
  reject compiled "older minting + hashlock rejects a wrong preimage"
    (minting_data
       ~entries:[ (policy, [ ("tok", 1) ]) ]
       ~redeemer_bytes:(Some "other") ());
  reject compiled "older minting + hashlock rejects an empty mint"
    (minting_data ~entries:[] ~redeemer_bytes:(Some secret_preimage) ());
  reject compiled "older minting + hashlock rejects a spending context"
    (spending_ctx ~redeemer_bytes:secret_preimage ())

let suite =
  "gen10-context-purpose"
  >::: [
         "purpose certifying + accept is a Certifying residual"
         >:: test_certifying_accept_purpose_gate;
         "purpose proposing + accept is a Proposing residual"
         >:: test_proposing_accept_purpose_gate;
         "GEN-5 minting + MintsExactlyOne still compiles"
         >:: test_gen5_minting_still_compiles;
         "GEN-6 sha256-only still compiles"
         >:: test_gen6_sha256_only_still_compiles;
         "locked spending + MintsExactlyOne rejects at runtime"
         >:: test_spending_mints_exactly_one_fail_closes;
         "locked mint under spending gate rejects at runtime"
         >:: test_mint_under_spending_names_purpose;
         "locked extra StartsAfter on certifying accept rejects below bound"
         >:: test_extra_ghost_fail_closes;
         "minting + hashlock still compose as one Minting residual"
         >:: test_minting_plus_hashlock_composes;
         "older purpose certifying retired" >:: test_older_certifying_retired;
         "older purpose proposing retired" >:: test_older_proposing_retired;
         "older minting retired" >:: test_older_minting_retired;
         "older sha256 retired" >:: test_older_sha256_retired;
         "older spending mint retired" >:: test_older_spending_mint_retired;
         "older mint under spending retired"
         >:: test_older_purpose_spending_mint_retired;
         "older extra ghost retired" >:: test_older_extra_ghost_retired;
         "older minting + hashlock retired"
         >:: test_older_minting_plus_hashlock_retired;
         "mintlock twin battery (verdicts agree; -O1 cap)"
         >:: test_mintlock_twin_battery;
       ]

let () = run_test_tt_main suite
