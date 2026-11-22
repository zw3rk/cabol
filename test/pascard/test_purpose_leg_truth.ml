(* WO-OX-PASCARD-PURPOSE-LEGS-P0 — purpose coherence and conjunctive teaching
   legs. Public compile must stamp source purpose on the runtime guard and
   retain every checked require in source order (or refuse with one located
   unsupported-teaching-lowering diagnostic and no artifacts).

   Retirement disarmed (lane 88 r10): the older-route spellings below
   admit on the live older route — one value cell per old spelling.
   Conjunction verdicts keep their assertions on locked twins (same
   predicates, casts for datum reads, declared consts spelling frozen
   keys) and replay them on the older-route artifacts. Behaviors with no
   locked spelling keep precise refusals ([PASC-P5-E022]) and stay
   FLAGged explicitly:

   - two-sha256 conjunction (lane 88 r10 twin): two sha256 legs stay
     conjunctive on locked (the S-02 crash is fixed by composing each
     sha leg under an explicit Spending purpose declaration);
     verdict agreement default/-O1 plus the cost cap live in
     [test_two_sha256_conjunction]; the older spellings admit on the
     product route.
   - teaching-lowering [PASC-P5-E022] refusals (duplicate validity,
     deadline+paid, signer+signer_datum, unknown signer shortcut,
     StartsAfter literal): the locked lowerer accepts these combinations
     or refuses them with its own codes; the E022 class has no locked
     spelling, FLAGged; the older route keeps the precise refusal.
   - teaching source-map site pins (a4g stable names, purpose-guard O3
     counts, PROGRAM mapping) and case-arm nesting: teaching-route
     concepts with no locked spelling, FLAGged; the older spellings
     admit and publish the filename-provenance map law. *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module Diag = Cabol_backend.Diagnostic

let pkh_alice = "alice"
let pkh_bob = "bob"
let pkh_ben = "ben"

(* FAM-2 (user decision 2026-11-03): sources that pin a fixed signer or a
   fixed paid-to party must declare it as a const spelling a frozen 28-byte
   key. [key_ben] reuses the family frozen ben credential; [key_alice] is a
   clearly synthetic frozen key. Fixture vectors that must match carry the
   decoded keys; non-matching negatives keep short names as arbitrary bytes. *)
let frozen_ben_hex =
  "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
let frozen_alice_hex =
  "a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1"
let frozen_carol_hex =
  "c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2c2"

let compile src = Cabol_pascard.Pascard.compile_source src

let arts_of ~label src =
  let out = compile src in
  match out.Cabol_backend.Compile.artifacts with
  | Some a -> a
  | None ->
      assert_failure
        (label ^ ": expected artifacts; diagnostics="
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))

let spending_ctx ?(signatories = [ pkh_alice ]) ?(validity_lower = 0)
    ?(outputs = [ (pkh_ben, 40) ]) ?(redeemer_bytes = "") () =
  let base =
    Fx.to_script_context_data ~signatories ~validity_lower ~output_addrs:outputs
      (Fx.c01_accept_fixture ())
  in
  if redeemer_bytes = "" then base
  else
    match base with
    | Cabol_uplc.Uplc_ast.Constr (tag, [ txinfo; _; script_info ]) ->
        Cabol_uplc.Uplc_ast.Constr
          ( tag,
            [
              txinfo;
              Cabol_uplc.Uplc_ast.B (Bytes.of_string redeemer_bytes);
              script_info;
            ] )
    | data -> data

let minting_ctx ?(policy = String.make 28 'p') ?(entries = [])
    ?(input_refs = []) () =
  Fx.to_script_context_data
    ~mint:(Fx.data_mint_value entries) ~input_refs
    (Fx.Minting
       {
         currency_symbol = policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let decode_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex: " ^ hex)

let key_ben = decode_hex frozen_ben_hex
let key_alice = decode_hex frozen_alice_hex
let key_carol = decode_hex frozen_carol_hex

let assert_unit ~label arts data =
  let ev = Eval.evaluate_validator_with_data arts data in
  assert_bool
    (label ^ ": expected unit success; got " ^ Eval.string_of_outcome ev)
    (Eval.is_unit_success ev)

let assert_fail ~label arts data =
  let ev = Eval.evaluate_validator_with_data arts data in
  assert_bool
    (label ^ ": expected failure; got " ^ Eval.string_of_outcome ev)
    (Eval.is_failure ev)

(** Distinct from PASC-P5-E020 (extra/default case arm). *)
let unsupported_code = "PASC-P5-E022"

(* Self-contained CLI resolution for the precise-refusal cells (mirrors
   [pascard_cli] below, which is defined later in the file). *)
let retire_cli () =
  match Sys.getenv_opt "PASCARD_PURPOSE_CLI" with
  | Some path when Sys.file_exists path -> path
  | _ ->
      let root = Filename.dirname (Filename.dirname (Sys.getcwd ())) in
      let candidate =
        Filename.concat root "_build/default/src/pascard/pascard_main.exe"
      in
      if Sys.file_exists candidate then candidate
      else "_build/default/src/pascard/pascard_main.exe"

let contains_substring hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i =
    if i + n > m then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

(* Retirement disarmed (lane 88 r10): [assert_cli_retired] is retired
   with it — all pins are converted (admission + verdicts for compiling
   spellings, precise refusals for the E022 class).

   r10 item 4: [src] parses on no route, so the product CLI reports the
   precise located diagnostic (code + line + col) — never retired. *)
let assert_cli_precise ~label ~code ~line ~col src =
  let cli = retire_cli () in
  if not (Sys.file_exists cli) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency \
       (L32: a missing injected exe is a real failure, not a skip)";
  let dir = Filename.temp_dir "purpose_precise_" "" in
  let src_path = Filename.concat dir "precise.pascard" in
  let uplc = Filename.concat dir "precise.uplc" in
  let oc = open_out_bin src_path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc src);
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove src_path with Sys_error _ -> ());
      (try Sys.remove uplc with Sys_error _ -> ());
      (try Sys.remove (uplc ^ ".map") with Sys_error _ -> ());
      (try Unix.rmdir dir with _ -> ()))
    (fun () ->
      let out_path = Filename.concat dir "precise.out" in
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s -o %s >%s 2>&1" (Filename.quote cli)
             (Filename.quote src_path) (Filename.quote uplc)
             (Filename.quote out_path))
      in
      let log =
        let ic = open_in_bin out_path in
        Fun.protect
          ~finally:(fun () -> close_in_noerr ic)
          (fun () -> really_input_string ic (in_channel_length ic))
      in
      (try Sys.remove out_path with Sys_error _ -> ());
      assert_bool (label ^ ": must refuse") (status <> 0);
      assert_bool (label ^ ": no artifact, got: " ^ log)
        (not (Sys.file_exists uplc));
      assert_bool
        (label ^ ": must carry [" ^ code ^ "], got: " ^ log)
        (contains_substring log ("[" ^ code ^ "]"));
      assert_bool
        (label ^ ": located at " ^ string_of_int line ^ ":"
        ^ string_of_int col ^ ", got: " ^ log)
        (contains_substring log
           (Printf.sprintf ":%d:%d:" line col)))

(* —— 1. Minting purpose must not emit a Spending guard —— *)

let minting_accept_source =
  {|program MintAccept;
params Context
purpose minting
begin
  accept
end.|}

(* Locked twin: the MintingScript cast gates the minting purpose. *)
let locked_minting_accept_source =
  {|program MintAccept;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  MintScript: PlutusV3.MintingScript;
begin
  MintScript :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  accept
end.|}

let test_minting_purpose_not_spending_guard _ =
  (* Retirement disarmed: the older route admits the minting accept and
     keeps the verdicts (rejects Spending, accepts Minting), matching
     the locked twin. *)
  let old_arts = arts_of ~label:"minting accept older route" minting_accept_source in
  assert_fail ~label:"older minting accept rejects Spending context" old_arts
    (spending_ctx ());
  assert_unit ~label:"older minting accept accepts Minting context" old_arts
    (minting_ctx ());
  let arts = arts_of ~label:"minting accept" locked_minting_accept_source in
  assert_fail ~label:"minting accept rejects Spending context" arts
    (spending_ctx ());
  assert_unit ~label:"minting accept accepts Minting context" arts
    (minting_ctx ())

(* —— 2. Two validity legs: both load-bearing; independent first/second mutants —— *)

let two_validity_source ~d1 ~d2 =
  Printf.sprintf
    {|program TwoValidity;
params Context
begin
  require Context.Validity.StartsAtOrAfter(%d);
  require Context.Validity.StartsAtOrAfter(%d);
  accept
end.|}
    d1 d2

(* Locked twin: two validity legs stay conjunctive (Spending cast,
   r13 ADDENDUM 8(1)). *)
let locked_two_validity_source ~d1 ~d2 =
  Printf.sprintf
    {|program TwoValidity;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, %d));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, %d));
  accept
end.|}
    d1 d2

(* Lane 88 r13 (ADDENDUM 8(1), audit): no-cast StartsAtOrAfter is a
   located refusal; the R2 documentary source moves to the refusal
   battery below and only the Spending-cast twin remains here. *)
let locked_one_validity_source =
  {|program OneValidity;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, 1000));
  accept
end.|}

let test_two_validity_conjunction _ =
  (* Retirement disarmed: the older route admits both conjunction
     members and keeps the verdicts — both bounds load-bearing,
     the single bound accepts the middle. *)
  let old_arts =
    arts_of ~label:"two validity older route"
      (two_validity_source ~d1:1000 ~d2:2000)
  in
  assert_fail ~label:"older validity between bounds fails" old_arts
    (spending_ctx ~validity_lower:1500 ());
  assert_fail ~label:"older validity meets first only" old_arts
    (spending_ctx ~validity_lower:1000 ());
  assert_unit ~label:"older validity meets both" old_arts
    (spending_ctx ~validity_lower:2000 ());
  let old_single_arts =
    arts_of ~label:"one validity older route"
      {|program OneValidity;
params Context
begin
  require Context.Validity.StartsAtOrAfter(1000);
  accept
end.|}
  in
  assert_unit ~label:"older single validity accepts 1500" old_single_arts
    (spending_ctx ~validity_lower:1500 ());
  let src = locked_two_validity_source ~d1:1000 ~d2:2000 in
  let arts = arts_of ~label:"two validity" src in
  assert_fail ~label:"validity between bounds fails" arts
    (spending_ctx ~validity_lower:1500 ());
  assert_fail ~label:"validity meets first only" arts
    (spending_ctx ~validity_lower:1000 ());
  assert_unit ~label:"validity meets both" arts
    (spending_ctx ~validity_lower:2000 ());
  let mutant_first =
    arts_of ~label:"validity mutant first"
      (locked_two_validity_source ~d1:500 ~d2:2000)
  in
  assert_bool "mutating first validity changes UPLC"
    (arts.Arts.uplc_text <> mutant_first.Arts.uplc_text);
  assert_unit ~label:"mutant first still needs 2000" mutant_first
    (spending_ctx ~validity_lower:2000 ());
  assert_fail ~label:"mutant first rejects 1500" mutant_first
    (spending_ctx ~validity_lower:1500 ());
  let mutant_second =
    arts_of ~label:"validity mutant second"
      (locked_two_validity_source ~d1:1000 ~d2:3000)
  in
  assert_bool "mutating second validity changes UPLC"
    (arts.Arts.uplc_text <> mutant_second.Arts.uplc_text);
  assert_fail ~label:"mutant second rejects 2000" mutant_second
    (spending_ctx ~validity_lower:2000 ());
  let deleted = arts_of ~label:"validity delete second" locked_one_validity_source in
  assert_bool "deleting second validity changes UPLC"
    (arts.Arts.uplc_text <> deleted.Arts.uplc_text);
  assert_unit ~label:"deleted second accepts 1500" deleted
    (spending_ctx ~validity_lower:1500 ())

(* —— 2b. Installed-shaped public compile_legs: exact find_map RED ——
   Old V2_teaching.compile_legs used List.find_map on Validity and kept only
   the first deadline (1000). Retained eval at lower=1500 would then wrongly
   accept. Compositional bridge must keep both legs. *)

let test_public_compile_legs_two_validity_no_find_map _ =
  let module T = Cabol_pascard.V2_teaching in
  let out = T.compile_legs [ T.Validity 1000; T.Validity 2000 ] in
  let arts =
    match out.Cabol_backend.Compile.artifacts with
    | Some a -> a
    | None ->
        assert_failure
          ("public compile_legs two Validity: expected artifacts; diagnostics="
          ^ String.concat "; "
              (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))
  in
  assert_fail
    ~label:"public compile_legs rejects Spending lower=1500 (second Validity)"
    arts
    (spending_ctx ~validity_lower:1500 ());
  assert_fail
    ~label:"public compile_legs rejects lower=1000 (meets first only)" arts
    (spending_ctx ~validity_lower:1000 ());
  assert_unit ~label:"public compile_legs accepts Spending lower=2000" arts
    (spending_ctx ~validity_lower:2000 ())

(* —— 3. Two paid legs —— *)

(* FAM-2: the two paid-to parties are declared consts spelling frozen keys;
   the const block holds the hex so the vectors below carry the same bytes. *)
let two_paid_source ~a1 ~n1 ~a2 ~n2 =
  Printf.sprintf
    {|program TwoPaid;
params Context
const ben: PaymentKeyHash = "%s";
const carol: PaymentKeyHash = "%s";
begin
  require Context.Tx.ValuePaidToAtLeast(%s, %d);
  require Context.Tx.ValuePaidToAtLeast(%s, %d);
  accept
end.|}
    frozen_ben_hex frozen_carol_hex a1 n1 a2 n2

(* Locked twin: two paid-to legs stay conjunctive. *)
let locked_two_paid_source ~a1 ~n1 ~a2 ~n2 =
  Printf.sprintf
    {|program TwoPaid;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash =
    PaymentKeyHash('%s');
  carol: PaymentKeyHash =
    PaymentKeyHash('%s');
begin
  require(ValuePaidToAtLeast(ctx.TxInfo, %s, %d));
  require(ValuePaidToAtLeast(ctx.TxInfo, %s, %d));
  accept
end.|}
    frozen_ben_hex frozen_carol_hex a1 n1 a2 n2

let test_two_paid_conjunction _ =
  (* Retirement disarmed: the older route admits the paid conjunction
     and keeps the verdicts — each party load-bearing. *)
  let old_arts =
    arts_of ~label:"two paid older route"
      (two_paid_source ~a1:"ben" ~n1:40 ~a2:"carol" ~n2:10)
  in
  assert_fail ~label:"older paid missing carol" old_arts
    (spending_ctx ~outputs:[ (key_ben, 40) ] ());
  assert_fail ~label:"older paid missing ben" old_arts
    (spending_ctx ~outputs:[ (key_carol, 10) ] ());
  assert_unit ~label:"older paid both" old_arts
    (spending_ctx ~outputs:[ (key_ben, 40); (key_carol, 10) ] ());
  let src = locked_two_paid_source ~a1:"ben" ~n1:40 ~a2:"carol" ~n2:10 in
  let arts = arts_of ~label:"two paid" src in
  assert_fail ~label:"paid missing carol" arts
    (spending_ctx ~outputs:[ (key_ben, 40) ] ());
  assert_fail ~label:"paid missing ben" arts
    (spending_ctx ~outputs:[ (key_carol, 10) ] ());
  assert_unit ~label:"paid both" arts
    (spending_ctx ~outputs:[ (key_ben, 40); (key_carol, 10) ] ());
  let mutant_first =
    arts_of ~label:"paid mutant first"
      (locked_two_paid_source ~a1:"ben" ~n1:99 ~a2:"carol" ~n2:10)
  in
  assert_bool "mutating first paid changes UPLC"
    (arts.Arts.uplc_text <> mutant_first.Arts.uplc_text);
  let mutant_second =
    arts_of ~label:"paid mutant second"
      (locked_two_paid_source ~a1:"ben" ~n1:40 ~a2:"carol" ~n2:99)
  in
  assert_bool "mutating second paid changes UPLC"
    (arts.Arts.uplc_text <> mutant_second.Arts.uplc_text)

(* —— 4. Two message legs: distinct so a single-leg keep cannot look green —— *)

let two_message_source ~m1 ~m2 =
  Printf.sprintf
    {|program TwoMessage;
params Context
begin
  require Context.Redeemer.Message("%s");
  require Context.Redeemer.Message("%s");
  accept
end.|}
    m1 m2

(* Locked twin: the redeemer reads as bytes; two legs stay conjunctive
   and identical legs do not collapse (probed distinct via the product
   CLI before conversion). *)
let locked_two_message_source ~m1 ~m2 =
  Printf.sprintf
    {|program TwoMessage;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(ctx.Redeemer = '%s');
  require(ctx.Redeemer = '%s');
  accept
end.|}
    m1 m2

let locked_one_message_source =
  {|program OneMessage;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(ctx.Redeemer = 'hello');
  accept
end.|}

let test_two_message_conjunction _ =
  (* Distinct messages: honest conjunction cannot accept either alone.
     First-leg-only would wrongly accept m1 and ignore m2. *)
  (* Retirement disarmed: the older route admits both message members
     and keeps the verdicts — neither message alone accepts; the single
     message accepts its own. *)
  let old_arts =
    arts_of ~label:"two message older route"
      (two_message_source ~m1:"alpha" ~m2:"beta")
  in
  assert_fail ~label:"older message alpha alone must fail" old_arts
    (spending_ctx ~redeemer_bytes:"alpha" ());
  assert_fail ~label:"older message beta alone must fail" old_arts
    (spending_ctx ~redeemer_bytes:"beta" ());
  let old_single_arts =
    arts_of ~label:"single message older route"
      {|program OneMessage;
params Context
begin
  require Context.Redeemer.Message("hello");
  accept
end.|}
  in
  assert_unit ~label:"older single message accepts hello" old_single_arts
    (spending_ctx ~redeemer_bytes:"hello" ());
  let src = locked_two_message_source ~m1:"alpha" ~m2:"beta" in
  let arts = arts_of ~label:"two message" src in
  assert_fail ~label:"message alpha alone must fail" arts
    (spending_ctx ~redeemer_bytes:"alpha" ());
  assert_fail ~label:"message beta alone must fail" arts
    (spending_ctx ~redeemer_bytes:"beta" ());
  let mutant_first =
    arts_of ~label:"message mutant first"
      (locked_two_message_source ~m1:"ALPHA" ~m2:"beta")
  in
  assert_bool "mutating first message changes UPLC"
    (arts.Arts.uplc_text <> mutant_first.Arts.uplc_text);
  let mutant_second =
    arts_of ~label:"message mutant second"
      (locked_two_message_source ~m1:"alpha" ~m2:"BETA")
  in
  assert_bool "mutating second message changes UPLC"
    (arts.Arts.uplc_text <> mutant_second.Arts.uplc_text);
  (* Redundant identical legs must still not collapse to a single require. *)
  let twin = locked_two_message_source ~m1:"hello" ~m2:"hello" in
  let twin_arts = arts_of ~label:"twin message" twin in
  let single = arts_of ~label:"single message" locked_one_message_source in
  assert_bool "two identical message legs must not collapse to one"
    (twin_arts.Arts.uplc_text <> single.Arts.uplc_text)

(* —— 5. Two SHA-256 legs —— *)

let digest_a =
  "7ea8727d5f5a31d138a09da8f037ec2233bf224c66a27f79aa350aaa1eec1ebf"
let digest_b =
  "769dd0c7de94c9d1d3f1f9ee05c94761c8be536afec78e2bc85213574cf006e9"
(* Two-sha256 conjunction twins below (lane 88 r10): the locked crash is
   fixed; the older spellings admit on the live older route.
   [digest_secret] is the sha256 of [preimage_secret] (the D-P
   prior-sha256 pair). *)

let two_sha256_source ~h1 ~h2 =
  Printf.sprintf
    {|program TwoSha256;
params Context
begin
  require Context.Redeemer.Sha256("%s");
  require Context.Redeemer.Sha256("%s");
  accept
end.|}
    h1 h2

(* Locked twin (lane 88 r10, item 2): two sha256 legs stay conjunctive.
   The guardless sha fragment used to crash the locked compiler with an
   uncaught [Invalid_argument "A4G-E-UNGATED-CONTEXT"] whenever a sha
   leg was followed by a context-reading continuation (the S-02
   ungated-context backstop); each sha leg now composes under an
   explicit Spending purpose declaration (the locked envelope already
   narrows SpendingScript, so the inner gate always passes). The
   battery below proves verdict-for-verdict agreement with the older
   route (default and -O1) plus the cost cap (ledger-context off <=
   old; ON rises only the ruling-18 gate). The older artifacts are
   compiled on the product route now that the retirement is disarmed. *)
module Sha_pol = Cabol_common.Check_policy
module Sha_opt = Cabol_common.Optimization_level
module Sha_costs = Cabol_pascard.Flagship_envelope
module Sha_u = Cabol_uplc.Uplc_ast

let preimage_secret = "secret"
let digest_secret =
  "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

let locked_two_sha256_source ~h1 ~h2 =
  Printf.sprintf
    {|program TwoSha256;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(Sha256(ctx.TxInfo, '%s'));
  require(Sha256(ctx.TxInfo, '%s'));
  accept
end.|}
    h1 h2

let locked_one_sha256_source ~h =
  Printf.sprintf
    {|program OneSha256;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(Sha256(ctx.TxInfo, '%s'));
  accept
end.|}
    h

let sha_artifact_of ~label outcome =
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not (Diag.has_error outcome.Cabol_backend.Compile.diagnostics) ->
      arts
  | _ ->
      assert_failure
        (label ^ ": did not compile: "
        ^ String.concat "\n"
            (List.map Diag.to_string
               outcome.Cabol_backend.Compile.diagnostics))

let sha_ledger_off_policy () =
  match Sha_pol.add_unchecked Sha_pol.empty_cli "ledger-context" with
  | Error message -> assert_failure message
  | Ok cli -> Sha_pol.merge ~cli ~source:[]

(* Retirement disarmed: the older sha twin compiles on the live product
   route (the teaching/canonical route it shared the lowerer with), so the
   agreement battery below proves the verdicts of the artifacts the
   product route actually ships. *)
let compile_old_sha ~opt src =
  sha_artifact_of ~label:"older sha twin"
    (match opt with
    | None -> Cabol_pascard.Pascard.compile_source src
    | Some level ->
        Cabol_pascard.Pascard.compile_source_with
          ~requested_optimization:level src)

let compile_new_sha ~opt ~ledger src =
  let check_policy =
    if ledger then Sha_pol.all_on else sha_ledger_off_policy ()
  in
  sha_artifact_of ~label:("locked sha twin" ^ if ledger then " on" else " off")
    (match opt with
    | None -> Cabol_pascard.Pascard.compile_source ~check_policy src
    | Some level ->
        Cabol_pascard.Pascard.compile_source_with ~requested_optimization:level
          ~check_policy src)

(* Render Data the way pluc parses an applied constant (old syntax —
   same recipe as test_ep_output_datum.ml [render_data]). *)
let rec sha_render_data = function
  | Sha_u.Constr (tag, fields) ->
      Printf.sprintf "Constr %s [%s]" (Z.to_string tag)
        (String.concat ", " (List.map sha_render_data fields))
  | Sha_u.I n -> Printf.sprintf "I %s" (Z.to_string n)
  | Sha_u.B bytes ->
      let buf = Buffer.create 8 in
      Bytes.iter
        (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
        bytes;
      "B #" ^ Buffer.contents buf
  | Sha_u.DataList ds ->
      Printf.sprintf "List [%s]"
        (String.concat ", " (List.map sha_render_data ds))
  | Sha_u.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) ->
                Printf.sprintf "(%s, %s)" (sha_render_data k)
                  (sha_render_data v))
              pairs))

let sha_arg_of_data d = Printf.sprintf "(con data (%s))" (sha_render_data d)

let sha_cost_of ~label arts ctx =
  match
    Sha_costs.cost_with_data ~data:(sha_arg_of_data ctx) arts.Arts.uplc_text
  with
  | Sha_costs.Measured_cost { cpu; memory } -> (cpu, memory)
  | Sha_costs.Uncosted reason ->
      assert_failure (label ^ ": uncosted: " ^ reason)

let sha_assert_cost_le ~label (old_cpu, old_mem) (new_cpu, new_mem) =
  assert_bool
    (Printf.sprintf "%s: twin CPU %d <= old CPU %d" label new_cpu old_cpu)
    (new_cpu <= old_cpu);
  assert_bool
    (Printf.sprintf "%s: twin mem %d <= old mem %d" label new_mem old_mem)
    (new_mem <= old_mem)

let with_redeemer_data redeemer ctx =
  match ctx with
  | Sha_u.Constr (tag, [ txinfo; _; script_info ]) ->
      Sha_u.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

(* Lane 88 r12 (BL-1/B2): envelope mutants of a ScriptContext. TxInfo
   tag/arity/kind mutants; ScriptInfo purpose/arity/kind mutants. *)
let with_txinfo_data txinfo ctx =
  match ctx with
  | Sha_u.Constr (tag, [ _; redeemer; script_info ]) ->
      Sha_u.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

let with_scriptinfo_data script_info ctx =
  match ctx with
  | Sha_u.Constr (tag, [ txinfo; redeemer; _ ]) ->
      Sha_u.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

let txinfo_fields ctx =
  match ctx with
  | Sha_u.Constr (_, [ Sha_u.Constr (_, fields); _; _ ]) -> fields
  | _ -> assert_failure "sha battery: TxInfo not Constr[..16..]"

let run_two_sha256_agrees ~label ~opt =
  (* Identical digests: the conjunction accepts exactly the preimage —
     non-vacuous agreement. Distinct digests (the surveyed shape): no
     redeemer hashes to both, so both routes always reject. *)
  let old_same =
    compile_old_sha ~opt
      (two_sha256_source ~h1:digest_secret ~h2:digest_secret)
  in
  let off_same =
    compile_new_sha ~opt ~ledger:false
      (locked_two_sha256_source ~h1:digest_secret ~h2:digest_secret)
  in
  let on_same =
    compile_new_sha ~opt ~ledger:true
      (locked_two_sha256_source ~h1:digest_secret ~h2:digest_secret)
  in
  let old_distinct =
    compile_old_sha ~opt (two_sha256_source ~h1:digest_secret ~h2:digest_a)
  in
  let off_distinct =
    compile_new_sha ~opt ~ledger:false
      (locked_two_sha256_source ~h1:digest_secret ~h2:digest_a)
  in
  let on_distinct =
    compile_new_sha ~opt ~ledger:true
      (locked_two_sha256_source ~h1:digest_secret ~h2:digest_a)
  in
  let check ~what wants arts ctx =
    let ev = Eval.evaluate_validator_with_data arts ctx in
    (match wants with
    | `Accept ->
        assert_bool
          (what ^ ": expected unit success; got " ^ Eval.string_of_outcome ev)
          (Eval.is_unit_success ev)
    | `Reject ->
        assert_bool
          (what ^ ": expected failure; got " ^ Eval.string_of_outcome ev)
          (Eval.is_failure ev))
  in
  (* Lane 88 r12 (BL-1/B2): per-artifact verdicts for envelope rows:
     the older route and the ledger-on twin agree; the ledger-off
     twin drops the envelope checks (a non-Constr TxInfo still faults
     the degraded unwrap). *)
  let check3 ~what ~old ~off ~on ctx =
    check ~what:("older/" ^ what) old old_same ctx;
    check ~what:("twin-off/" ^ what) off off_same ctx;
    check ~what:("twin-on/" ^ what) on on_same ctx
  in
  let accept_ctx = spending_ctx ~redeemer_bytes:preimage_secret () in
  let wrong_ctx = spending_ctx ~redeemer_bytes:"nope" () in
  let nonbytes_ctx =
    with_redeemer_data
      (Sha_u.Constr (Z.zero, []))
      (spending_ctx ~redeemer_bytes:preimage_secret ())
  in
  let empty_ctx = spending_ctx () in
  List.iter
    (fun (name, wants, ctx, old_arts, off_arts, on_arts) ->
      check ~what:("older/" ^ name) wants old_arts ctx;
      check ~what:("twin-off/" ^ name) wants off_arts ctx;
      check ~what:("twin-on/" ^ name) wants on_arts ctx)
    [
      ("same-accept", `Accept, accept_ctx, old_same, off_same, on_same);
      ("same-wrong-reject", `Reject, wrong_ctx, old_same, off_same, on_same);
      ( "same-nonbytes-reject", `Reject, nonbytes_ctx, old_same, off_same,
        on_same );
      ("same-empty-reject", `Reject, empty_ctx, old_same, off_same, on_same);
      ( "distinct-secret-reject", `Reject, accept_ctx, old_distinct,
        off_distinct, on_distinct );
      ( "distinct-wrong-reject", `Reject, wrong_ctx, old_distinct,
        off_distinct, on_distinct );
    ];
  (* Lane 88 r12 (BL-1): the staged TxInfo envelope check the older
     route enforces on the sha path (tag/arity/kind mutants reject
     there). The ledger-off twin drops the envelope (accepts tag/arity
     mutants; a non-Constr TxInfo faults the degraded unwrap). *)
  let fields = txinfo_fields accept_ctx in
  let drop_last fs =
    match List.rev fs with _ :: rest -> List.rev rest | [] -> []
  in
  let tx_tag1 =
    with_txinfo_data (Sha_u.Constr (Z.one, fields)) accept_ctx
  in
  let tx_ar15 =
    with_txinfo_data
      (Sha_u.Constr (Z.zero, drop_last fields))
      accept_ctx
  in
  let tx_ar17 =
    with_txinfo_data
      (Sha_u.Constr (Z.zero, fields @ [ Sha_u.I Z.zero ]))
      accept_ctx
  in
  let tx_int = with_txinfo_data (Sha_u.I (Z.of_int 7)) accept_ctx in
  check3 ~what:"txinfo-tag1-reject" ~old:`Reject ~off:`Accept ~on:`Reject
    tx_tag1;
  check3 ~what:"txinfo-arity15-reject" ~old:`Reject ~off:`Accept ~on:`Reject
    tx_ar15;
  check3 ~what:"txinfo-arity17-reject" ~old:`Reject ~off:`Accept ~on:`Reject
    tx_ar17;
  check3 ~what:"txinfo-int-reject" ~old:`Reject ~off:`Reject ~on:`Reject
    tx_int;
  (* Lane 88 r12 (B2): wrong-purpose and malformed ScriptInfo rows.
     The R2 sha twin keeps the Spending fragment guard (its only
     protection), so it rejects exactly like the Spending-default
     older program; a non-Constr ScriptInfo faults the R2 unwrap at
     default and rejects named at -O1 (verdict Reject either way). *)
  let si_of tag fs = Sha_u.Constr (Z.of_int tag, fs) in
  let si_spending ctx =
    match ctx with
    | Sha_u.Constr (_, [ _; _; si ]) -> si
    | _ -> assert_failure "sha battery: context shape"
  in
  let spending_si = si_spending accept_ctx in
  let spending_fields =
    match spending_si with
    | Sha_u.Constr (_, fs) -> fs
    | _ -> assert_failure "sha battery: ScriptInfo not Constr"
  in
  let policy28 = Sha_u.B (Bytes.make 28 'a') in
  let cred28 = Sha_u.Constr (Z.zero, [ Sha_u.B (Bytes.make 28 'b') ]) in
  List.iter
    (fun (name, si) ->
      check3 ~what:name ~old:`Reject ~off:`Reject ~on:`Reject
        (with_scriptinfo_data si accept_ctx))
    [
      ("si-minting-reject", si_of 0 [ policy28 ]);
      ("si-rewarding-reject", si_of 2 [ cred28 ]);
      ( "si-certifying-reject",
        si_of 3 [ Sha_u.I Z.zero; spending_si ] );
      ("si-voting-reject", si_of 4 [ spending_si ]);
      ("si-proposing-reject", si_of 5 [ spending_si ]);
      ("si-arity-plus1-reject", si_of 1 (spending_fields @ [ Sha_u.I Z.zero ]));
      ("si-arity-minus1-reject", si_of 1 (drop_last spending_fields));
      ("si-int-reject", Sha_u.I (Z.of_int 7));
    ];
  (* The conjunction is real: identical legs do not collapse to one,
     and mutating either digest changes the program (message-leg
     precedent). *)
  let single =
    compile_new_sha ~opt ~ledger:false
      (locked_one_sha256_source ~h:digest_secret)
  in
  assert_bool "two identical sha legs must not collapse to one"
    (off_same.Arts.uplc_text <> single.Arts.uplc_text);
  let mutant =
    compile_new_sha ~opt ~ledger:false
      (locked_two_sha256_source ~h1:digest_a ~h2:digest_secret)
  in
  assert_bool "mutating the first digest changes UPLC"
    (off_same.Arts.uplc_text <> mutant.Arts.uplc_text);
  (* Cost cap on the accept path: ledger-context off <= old; the ON
     column is reported for the ruling-18 gate. (pluc emits no cost
     line for error-term failures, so reject paths are
     verdict-agreement only.) *)
  let old_cost = sha_cost_of ~label:"old/accept" old_same accept_ctx in
  let off_cost = sha_cost_of ~label:"twin-off/accept" off_same accept_ctx in
  let on_cost = sha_cost_of ~label:"twin-on/accept" on_same accept_ctx in
  let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
  Printf.printf "sha-twin cost %s accept: old=%s off=%s on=%s\n%!" label
    (show old_cost) (show off_cost) (show on_cost);
  sha_assert_cost_le ~label:("sha-twin/" ^ label ^ "/accept") old_cost off_cost

let test_two_sha256_conjunction _ =
  (* Retirement disarmed: both older spellings admit on the product
     route (the agreement battery below replays the verdicts on the
     product-route artifacts at both opt levels). *)
  ignore
    (compile_old_sha ~opt:None
       (two_sha256_source ~h1:digest_a ~h2:digest_b));
  ignore
    (compile_old_sha ~opt:None
       (Printf.sprintf
          {|program OneSha256;
params Context
begin
  require Context.Redeemer.Sha256("%s");
  accept
end.|}
          digest_a));
  run_two_sha256_agrees ~label:"default" ~opt:None

let test_two_sha256_conjunction_o1 _ =
  run_two_sha256_agrees ~label:"-O1" ~opt:(Some Sha_opt.O1)

(* —— 6. Two authority legs —— *)

let txid_a_hex = String.make 64 'a'
let txid_b_hex = String.make 64 'b'
let txid_a = decode_hex txid_a_hex
let txid_b = decode_hex txid_b_hex

let two_authority_source ~tx1 ~ix1 ~tx2 ~ix2 =
  Printf.sprintf
    {|program TwoAuthority;
params Context
purpose minting
begin
  require Context.Tx.AuthoritySpent("%s", %d);
  require Context.Tx.AuthoritySpent("%s", %d);
  accept
end.|}
    tx1 ix1 tx2 ix2

(* Locked twin: two authority legs stay conjunctive behind the
   MintingScript cast. *)
let locked_two_authority_source ~tx1 ~ix1 ~tx2 ~ix2 =
  Printf.sprintf
    {|program TwoAuthority;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  MintScript: PlutusV3.MintingScript;
begin
  MintScript :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(AuthoritySpent(ctx.TxInfo, '%s', %d));
  require(AuthoritySpent(ctx.TxInfo, '%s', %d));
  accept
end.|}
    tx1 ix1 tx2 ix2

let test_two_authority_conjunction _ =
  (* Retirement disarmed: the older route admits the authority
     conjunction and keeps the verdicts — both present accepts,
     a missing one (or a Spending context) rejects. *)
  let old_arts =
    arts_of ~label:"two authority older route"
      (two_authority_source ~tx1:txid_a_hex ~ix1:0 ~tx2:txid_b_hex ~ix2:1)
  in
  let policy = String.make 28 'p' in
  assert_unit ~label:"older both authorities present" old_arts
    (minting_ctx ~policy ~input_refs:[ (txid_a, 0); (txid_b, 1) ] ());
  assert_fail ~label:"older missing second authority" old_arts
    (minting_ctx ~policy ~input_refs:[ (txid_a, 0) ] ());
  assert_fail ~label:"older authority program rejects Spending" old_arts
    (spending_ctx ());
  let src =
    locked_two_authority_source ~tx1:txid_a_hex ~ix1:0 ~tx2:txid_b_hex ~ix2:1
  in
  let arts = arts_of ~label:"two authority" src in
  let policy = String.make 28 'p' in
  let both =
    minting_ctx ~policy ~input_refs:[ (txid_a, 0); (txid_b, 1) ] ()
  in
  let only_first = minting_ctx ~policy ~input_refs:[ (txid_a, 0) ] () in
  assert_unit ~label:"both authorities present" arts both;
  assert_fail ~label:"missing second authority" arts only_first;
  assert_fail ~label:"authority program rejects Spending" arts (spending_ctx ());
  let mutant_first =
    arts_of ~label:"authority mutant first"
      (locked_two_authority_source ~tx1:txid_a_hex ~ix1:9 ~tx2:txid_b_hex
         ~ix2:1)
  in
  assert_bool "mutating first authority changes UPLC"
    (arts.Arts.uplc_text <> mutant_first.Arts.uplc_text);
  let mutant_second =
    arts_of ~label:"authority mutant second"
      (locked_two_authority_source ~tx1:txid_a_hex ~ix1:0 ~tx2:txid_b_hex
         ~ix2:2)
  in
  assert_bool "mutating second authority changes UPLC"
    (arts.Arts.uplc_text <> mutant_second.Arts.uplc_text)

(* —— 7. Mixed legs (signer ∧ validity ∧ paid) —— *)

(* FAM-2: the fixed signer and the fixed paid-to party are declared consts
   spelling frozen keys; the const block holds the hex so the vectors below
   carry the same decoded bytes. *)
let mixed_source =
  Printf.sprintf
    {|program MixedLegs;
params Context
const alice: PaymentKeyHash = "%s";
const ben: PaymentKeyHash = "%s";
begin
  require Context.Tx.SignedBy(alice);
  require Context.Validity.StartsAtOrAfter(1000);
  require Context.Tx.ValuePaidToAtLeast(ben, 40);
  accept
end.|}
    frozen_alice_hex frozen_ben_hex

(* Locked twin: signer, validity and paid legs stay conjunctive
   (Spending cast, r13 ADDENDUM 8(1)). *)
let locked_mixed_source =
  Printf.sprintf
    {|program MixedLegs;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  alice: PaymentKeyHash =
    PaymentKeyHash('%s');
  ben: PaymentKeyHash =
    PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, alice));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, 1000));
  require(ValuePaidToAtLeast(ctx.TxInfo, ben, 40));
  accept
end.|}
    frozen_alice_hex frozen_ben_hex

let test_mixed_legs_preserve_all _ =
  (* Retirement disarmed: the older route admits the mixed conjunction
     and keeps the verdicts — each leg load-bearing, all ok accepts. *)
  let old_arts = arts_of ~label:"mixed legs older route" mixed_source in
  assert_fail ~label:"older mixed missing signer" old_arts
    (spending_ctx ~signatories:[ pkh_bob ] ~validity_lower:1000
       ~outputs:[ (key_ben, 40) ] ());
  assert_fail ~label:"older mixed missing validity" old_arts
    (spending_ctx ~signatories:[ key_alice ] ~validity_lower:0
       ~outputs:[ (key_ben, 40) ] ());
  assert_fail ~label:"older mixed missing paid" old_arts
    (spending_ctx ~signatories:[ key_alice ] ~validity_lower:1000
       ~outputs:[ (key_ben, 1) ] ());
  assert_unit ~label:"older mixed all ok" old_arts
    (spending_ctx ~signatories:[ key_alice ] ~validity_lower:1000
       ~outputs:[ (key_ben, 40) ] ());
  let arts = arts_of ~label:"mixed" locked_mixed_source in
  assert_fail ~label:"mixed missing signer" arts
    (spending_ctx ~signatories:[ pkh_bob ] ~validity_lower:1000
       ~outputs:[ (key_ben, 40) ] ());
  assert_fail ~label:"mixed missing validity" arts
    (spending_ctx ~signatories:[ key_alice ] ~validity_lower:0
       ~outputs:[ (key_ben, 40) ] ());
  assert_fail ~label:"mixed missing paid" arts
    (spending_ctx ~signatories:[ key_alice ] ~validity_lower:1000
       ~outputs:[ (key_ben, 1) ] ());
  assert_unit ~label:"mixed all ok" arts
    (spending_ctx ~signatories:[ key_alice ] ~validity_lower:1000
       ~outputs:[ (key_ben, 40) ] ())

(* —— 8. Datum shortcut (teaching Datum.* fields) —— *)

let datum_shortcut_source =
  {|program DatumShortcut;
params Context
purpose spending
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

(* Locked twin: Pascal record + SpendingScript/Datum casts. The cast
   enforces the 28-byte beneficiary, so the battery carries the decoded
   ben key in the datum. *)
let locked_datum_shortcut_source =
  {|program DatumShortcut;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VestingDatum = record
    beneficiary: PaymentKeyHash;
    deadline: Integer;
  end;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatum;
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  accept
end.|}

let test_datum_shortcut_keeps_both_legs _ =
  (* Retirement disarmed: the older route admits the datum shortcut and
     keeps the verdicts — both legs load-bearing, Minting rejected. *)
  let old_arts =
    arts_of ~label:"datum shortcut older route" datum_shortcut_source
  in
  let fx =
    Fx.Spending
      {
        tx_id = "datum-short";
        out_index = 0;
        redeemer_int = 0;
        deadline_posix_ms = 1000;
        lovelace_have = 100;
        lovelace_need = 0;
        datum_beneficiary = key_ben;
      }
  in
  let old_good =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:1000 fx
  in
  let old_bad_signer =
    Fx.to_script_context_data ~signatories:[ key_alice ] ~validity_lower:1000
      fx
  in
  let old_bad_time =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:0 fx
  in
  assert_unit ~label:"older datum both legs ok" old_arts old_good;
  assert_fail ~label:"older datum signer leg load-bearing" old_arts old_bad_signer;
  assert_fail ~label:"older datum validity leg load-bearing" old_arts old_bad_time;
  assert_fail ~label:"older datum shortcut rejects Minting context" old_arts
    (minting_ctx ());
  let arts = arts_of ~label:"datum shortcut" locked_datum_shortcut_source in
  let fx =
    Fx.Spending
      {
        tx_id = "datum-short";
        out_index = 0;
        redeemer_int = 0;
        deadline_posix_ms = 1000;
        lovelace_have = 100;
        lovelace_need = 0;
        datum_beneficiary = key_ben;
      }
  in
  let good =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:1000 fx
  in
  let bad_signer =
    Fx.to_script_context_data ~signatories:[ key_alice ] ~validity_lower:1000
      fx
  in
  let bad_time =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:0 fx
  in
  assert_unit ~label:"datum both legs ok" arts good;
  assert_fail ~label:"datum signer leg load-bearing" arts bad_signer;
  assert_fail ~label:"datum validity leg load-bearing" arts bad_time;
  (* Backend_input.purpose is metadata only — Guard_spending must reject a
     well-formed Minting ScriptContext. *)
  assert_fail ~label:"datum shortcut rejects Minting context" arts
    (minting_ctx ())

(* Unknown Signer_datum field must not compile as the beneficiary shortcut. *)
let datum_unknown_signer_source =
  {|program DatumUnknownSigner;
params Context
purpose spending
type VaultDatum record
  custodian: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(Datum.custodian);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

(* FLAG (FAM-1, no locked spelling): the unknown-signer-shortcut [E022]
   refusal. The teaching shortcut only recognizes [Datum.beneficiary];
   the locked surface has no signer shortcut — any declared
   [PaymentKeyHash] field works in [SignedBy] — so the E022 class has no
   locked spelling. The older route keeps the precise refusal. *)
let test_datum_unknown_signer_field_no_locked_spelling_flagged _ =
  assert_cli_precise ~label:"unknown Datum signer field"
    ~code:"PASC-P5-E022" ~line:9 ~col:3 datum_unknown_signer_source

(* Extra duplicate Validity_datum must not collapse into one Datum_bound. *)
let datum_duplicate_validity_source =
  {|program DatumDupValidity;
params Context
purpose spending
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

(* FLAG (FAM-1, no locked spelling): the duplicate-validity [E022]
   refusal. The locked lowerer accepts the duplicated leg (verified: the
   locked twin of this shape compiles via the product CLI), so the E022
   class has no locked spelling. The older route keeps the precise refusal. *)
let test_datum_duplicate_validity_no_locked_spelling_flagged _ =
  assert_cli_precise ~label:"duplicate Datum.deadline validity"
    ~code:"PASC-P5-E022" ~line:11 ~col:3 datum_duplicate_validity_source

(* N1 (user decision 2026-11-03): field spelling is not a new leg — this
   flat datum-signer-plus-validity body over the declared unlock_time
   field compiles on the shared composition path (CU-041 is the same
   shape). The admission test lives beside the other datum-composition
   tests below (test_datum_unlock_time_validity_admits). *)
let datum_unlock_time_validity_source =
  {|program DatumUnknownValidity;
params Context
purpose spending
type VestingDatum record
  beneficiary: PaymentKeyHash;
  unlock_time: Integer;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.unlock_time);
  accept
end.|}

(* —— 9. Deliberate unsupported: literal StartsAfter (FC06-only) —— *)

let starts_after_literal_source =
  {|program BadStartsAfter;
params Context
begin
  require Context.Validity.StartsAfter(1000);
  accept
end.|}

(* FLAG (FAM-1, no locked spelling): the StartsAfter-literal [E022]
   refusal. The locked surface supports [StartsAfter] legs (verified: the
   locked twin of this shape compiles via the product CLI), so the E022
   class has no locked spelling. The older route keeps the precise refusal. *)
let test_starts_after_literal_no_locked_spelling_flagged _ =
  assert_cli_precise ~label:"StartsAfter literal" ~code:"PASC-P5-E022"
    ~line:4 ~col:3 starts_after_literal_source

(* —— 10. Accept must be terminal (located E012, not E022) —— *)

(* FAM-1 retirement (lane 88 r9): flat [PASC-P5-E012] ("accept must be
   the final statement") → locked [PASC-EP-E007] ("unreachable: the
   policy already ended"), measured via the product CLI before
   conversion. *)
let accept_not_terminal_code = "PASC-EP-E007"

let accept_not_terminal_message = "unreachable: the policy already ended"

(* FAM-2: the fixed signer is a declared const spelling a frozen key. *)
let after_accept_source =
  {|program AfterAccept;
params Context
const alice: PaymentKeyHash = "a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1";
begin
  accept
  require Context.Tx.SignedBy(alice);
end.|}

(* Locked twin: accept-then-require refuses with [PASC-EP-E007] at the
   require (measured via the product CLI before conversion). *)
let locked_after_accept_source =
  {|program AfterAccept;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  alice: PaymentKeyHash =
    PaymentKeyHash('a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1');
begin
  accept
  require(SignedBy(ctx.TxInfo, alice));
end.|}

(* Locked line 10: the require span ends at the closing paren (the
   trailing ';' is outside the statement span): columns 3..38 inclusive,
   exclusive end 39. *)
let assert_located_accept_not_terminal ~label ~via out =
  assert_equal ~msg:(label ^ ": artifacts=None (" ^ via ^ ")") None
    out.Cabol_backend.Compile.artifacts;
  let errors =
    List.filter
      (fun d -> d.Diag.severity = Diag.Error)
      out.Cabol_backend.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one error (" ^ via ^ ")") 1
    (List.length errors);
  let d = List.hd errors in
  assert_equal ~msg:(label ^ ": code (" ^ via ^ ")") accept_not_terminal_code
    d.Diag.code;
  assert_bool (label ^ ": not E022 (" ^ via ^ ")")
    (d.Diag.code <> unsupported_code);
  assert_equal ~msg:(label ^ ": message (" ^ via ^ ")")
    accept_not_terminal_message d.Diag.message;
  match d.Diag.primary with
  | None -> assert_failure (label ^ ": missing primary span (" ^ via ^ ")")
  | Some loc ->
      assert_equal ~msg:(label ^ ": start line (" ^ via ^ ")") 10
        loc.Diag.line_start;
      assert_equal ~msg:(label ^ ": end line (" ^ via ^ ")") 10 loc.Diag.line_end;
      assert_equal ~msg:(label ^ ": start column (" ^ via ^ ")") 3
        loc.Diag.col_start;
      assert_equal ~msg:(label ^ ": end column (" ^ via ^ ")") 39
        loc.Diag.col_end

let read_bin path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let data = really_input_string ic len in
  close_in ic;
  data

let write_bin path data =
  let oc = open_out_bin path in
  output_string oc data;
  close_out oc

let pascard_cli () =
  match Sys.getenv_opt "PASCARD_PURPOSE_CLI" with
  | Some path when Sys.file_exists path -> path
  | _ ->
      let root = Filename.dirname (Filename.dirname (Sys.getcwd ())) in
      let candidate =
        Filename.concat root "_build/default/src/pascard/pascard_main.exe"
      in
      if Sys.file_exists candidate then candidate
      else "_build/default/src/pascard/pascard_main.exe"

let test_accept_not_followed_by_require _ =
  (* r10 item 4: the older spelling parses nowhere (accept is not
     terminal, E012) → precise E012 at 6:3 (was retired in r9). The
     locked twin keeps E007 above. *)
  assert_cli_precise ~label:"after-accept older route" ~code:"PASC-P5-E012"
    ~line:6 ~col:3 after_accept_source;
  let dir = Filename.temp_dir "purpose_after_accept_" "" in
  let src_path = Filename.concat dir "AfterAccept.pascard" in
  let uplc = Filename.concat dir "out.uplc" in
  let map = uplc ^ ".map" in
  let sentinel_uplc = "SENTINEL-UPLC-UNCHANGED\n" in
  let sentinel_map = "SENTINEL-MAP-UNCHANGED\n" in
  write_bin src_path locked_after_accept_source;
  write_bin uplc sentinel_uplc;
  write_bin map sentinel_map;
  let file_out =
    Cabol_pascard.Pascard.compile_file ~output_file:uplc src_path
  in
  assert_located_accept_not_terminal ~label:"after-accept file"
    ~via:"compile_file" file_out;
  assert_equal ~msg:"after-accept file: uplc sentinel" sentinel_uplc
    (read_bin uplc);
  assert_equal ~msg:"after-accept file: map sentinel" sentinel_map
    (read_bin map);
  (* Reset sentinels before CLI so a partial write is observable. *)
  write_bin uplc sentinel_uplc;
  write_bin map sentinel_map;
  let cli = pascard_cli () in
  if not (Sys.file_exists cli) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let cmd =
    Printf.sprintf "%s compile %s -o %s --source-map >/dev/null 2>&1"
      (Filename.quote cli) (Filename.quote src_path) (Filename.quote uplc)
  in
  let status = Sys.command cmd in
  assert_bool "after-accept CLI: non-zero exit" (status <> 0);
  assert_equal ~msg:"after-accept CLI: uplc sentinel" sentinel_uplc
    (read_bin uplc);
  assert_equal ~msg:"after-accept CLI: map sentinel" sentinel_map (read_bin map)

(* Nested case-arm bodies are statement lists too — accept must stay terminal
   inside Cancel (and any nested list), not only at program.body. *)
let nested_case_after_accept_source =
  {|program NestedAfterAccept;
params Context
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(beneficiary);
    require Context.Validity.StartsAtOrAfter(1000);
    require Context.Tx.ValuePaidToAtLeast(beneficiary, 40);
    accept
  end;
  Cancel: begin
    accept
    require Context.Tx.SignedBy(custodian);
  end
  end
end.|}

(* FLAG (FAM-1, no locked spelling): case arms. The locked surface has
   no [case ... of] arms (branching is [if/then/else]), so the nested
   case-arm accept-terminal law has no locked spelling. The top-level
   law is kept above; the older-route spelling is pinned retired. *)
let test_nested_case_arm_no_locked_spelling_flagged _ =
  (* r10 item 4: the older spelling parses nowhere (undeclared
     beneficiary/custodian, E028 at 7:33) → precise (was retired in r9).
     The nested case-arm accept-terminal law itself still has no locked
     spelling. *)
  assert_cli_precise ~label:"nested case-arm older route"
    ~code:"PASC-P5-E028" ~line:7 ~col:33 nested_case_after_accept_source

(* —— 11. Law 7: teaching source maps, purpose API, CLI atomic publish —— *)

module Envelope = Cabol_pascard.Flagship_envelope
module V2 = Cabol_pascard.Canonical_v2
module Smr = Cabol_backend.Source_map_v3_reader

let teaching_map_source =
  {|program TeachMap;
params Context
purpose minting
begin
  accept
end.|}

let datum_shortcut_map_source = datum_shortcut_source

(** Public residual always-accept line form: compiles with artifacts but no
    source_map_v3 (distinct from the v2 teaching route under law 7). *)
let mapless_public_line_source = "program S\nrequire-always-accept\naccept\n"

let map_sources_json text =
  match Yojson.Safe.from_string text with
  | exception Yojson.Json_error msg ->
      assert_failure ("source map JSON: " ^ msg)
  | json -> (
      match Yojson.Safe.Util.member "sources" json with
      | `List [ `String s ] -> s
      | other ->
          assert_failure
            ("expected single sources entry; got "
            ^ Yojson.Safe.to_string other))

let assert_map_matches_uplc ~label ~uplc_text map_text =
  match
    Smr.validate_generated_text ~empty_policy:Smr.Require_nonempty
      ~generated_text:uplc_text map_text
  with
  | Error err ->
      assert_failure
        (label ^ ": validate_generated_text: " ^ Smr.error_to_string err)
  | Ok _ -> ()

let assert_teaching_source_map ~label ~src_path ~filename arts =
  match arts.Arts.source_map_v3 with
  | None -> assert_failure (label ^ ": missing source_map_v3")
  | Some map_text ->
      assert_map_matches_uplc ~label ~uplc_text:arts.Arts.uplc_text map_text;
      (match Envelope.validate_source_map_v3 map_text with
      | Error message ->
          assert_failure (label ^ ": envelope schema: " ^ message)
      | Ok metrics ->
          assert_bool (label ^ ": map has VLQ segments")
            (metrics.Envelope.decoded_vlq_segments > 0));
      let sources_entry = map_sources_json map_text in
      assert_bool
        (label ^ ": map sources use actual input filename (got "
       ^ sources_entry ^ ")")
        (String.equal sources_entry filename
        || String.equal sources_entry (Filename.basename filename)
        || String.equal sources_entry src_path
        || Filename.check_suffix sources_entry (Filename.basename filename))

(* —— PROGRAM provenance: must pin program declaration (L1 → line0=0), not PURPOSE ——
   teaching_map_source: L1 program / L3 purpose minting. Span_final maps PROGRAM
   from loc_table [_program]; without honest program.span evidence it wrongly
   inherits the purpose site. *)

(* FLAG (FAM-1, no locked spelling): the PROGRAM-mapping pin. The
   teaching map emits a named PROGRAM mapping at the program declaration;
   the locked map's program-site naming is its own (the locked map keeps
   a PROGRAM name — see the CLI probe — but the declaration-vs-purpose
   provenance law is teaching-route-specific). The older-route spelling
   admits and publishes the same filename-provenance map law; locked map
   validity is kept in the test above. *)
let test_teaching_program_mapping_no_locked_spelling_flagged _ =
  let dir = Filename.temp_dir "purpose_program_map_" "" in
  let src_path = Filename.concat dir "TeachMapProg.pascard" in
  let uplc = Filename.concat dir "TeachMapProg.uplc" in
  write_bin src_path teaching_map_source;
  let out = Cabol_pascard.Pascard.compile_file ~output_file:uplc src_path in
  (match out.Cabol_backend.Compile.artifacts with
  | None ->
      assert_failure
        ("older PROGRAM map: no artifacts; "
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))
  | Some arts ->
      assert_teaching_source_map ~label:"older PROGRAM map" ~src_path
        ~filename:src_path arts)

(* —— Fixed Signer + Validity_datum(deadline) — FC01-shaped composition —— *)

(* FAM-2: the fixed signer is a declared const spelling the frozen ben key. *)
let fixed_signer_datum_deadline_source =
  {|program FixedSignerDatumDeadline;
params Context
purpose spending
const ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(ben);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

(* Locked twin: fixed ben const + datum deadline leg. The datum
   beneficiary field is never read, so the fixture datum stays as-is. *)
let locked_fixed_signer_datum_deadline_source =
  Printf.sprintf
    {|program FixedSignerDatumDeadline;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash =
    PaymentKeyHash('%s');
type
  VestingDatum = record
    beneficiary: PaymentKeyHash;
    deadline: Integer;
  end;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatum;
  require(SignedBy(ctx.TxInfo, ben));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  accept
end.|}
    frozen_ben_hex

let test_fixed_signer_plus_validity_datum _ =
  (* Retirement disarmed: the older route admits the fixed-signer
     composition and keeps the verdicts. *)
  let old_arts =
    arts_of ~label:"fixed signer + datum deadline older route"
      fixed_signer_datum_deadline_source
  in
  let fx =
    Fx.Spending
      {
        tx_id = "fixed-ddl";
        out_index = 0;
        redeemer_int = 0;
        deadline_posix_ms = 1000;
        lovelace_have = 100;
        lovelace_need = 0;
        datum_beneficiary = "c01_beneficiary_pkh";
      }
  in
  let old_good =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:1000 fx
  in
  let old_bad_signer =
    Fx.to_script_context_data ~signatories:[ pkh_alice ] ~validity_lower:1000 fx
  in
  let old_bad_time =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:0 fx
  in
  assert_unit ~label:"older fixed+datum both legs ok" old_arts old_good;
  assert_fail ~label:"older fixed signer leg load-bearing" old_arts old_bad_signer;
  assert_fail ~label:"older datum deadline leg load-bearing" old_arts old_bad_time;
  assert_fail ~label:"older fixed+datum rejects Minting" old_arts (minting_ctx ());
  let arts =
    arts_of ~label:"fixed signer + datum deadline"
      locked_fixed_signer_datum_deadline_source
  in
  (* Portfolio sc() keeps c01_beneficiary_pkh in the datum; the fixed signer
     is [ben], independent of the datum beneficiary field. *)
  let fx =
    Fx.Spending
      {
        tx_id = "fixed-ddl";
        out_index = 0;
        redeemer_int = 0;
        deadline_posix_ms = 1000;
        lovelace_have = 100;
        lovelace_need = 0;
        datum_beneficiary = "c01_beneficiary_pkh";
      }
  in
  let good =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:1000 fx
  in
  let bad_signer =
    Fx.to_script_context_data ~signatories:[ pkh_alice ] ~validity_lower:1000 fx
  in
  let bad_time =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:0 fx
  in
  assert_unit ~label:"fixed+datum both legs ok" arts good;
  assert_fail ~label:"fixed signer leg load-bearing" arts bad_signer;
  assert_fail ~label:"datum deadline leg load-bearing" arts bad_time;
  assert_fail ~label:"fixed+datum rejects Minting" arts (minting_ctx ());
  (* FLAG (FAM-1, no locked spelling): the teaching-route a4g site pins
     (teaching.signer at L10C3, datum-deadline at L11C3) name
     teaching-lowerer fragments; the locked map uses its own sites. The
     locked twin keeps a validating map with real filename provenance. *)
  let dir = Filename.temp_dir "fixed_signer_map_" "" in
  let src_path = Filename.concat dir "FixedSignerDatumDeadline.pascard" in
  let uplc = Filename.concat dir "out.uplc" in
  write_bin src_path locked_fixed_signer_datum_deadline_source;
  let out = Cabol_pascard.Pascard.compile_file ~output_file:uplc src_path in
  match out.Cabol_backend.Compile.artifacts with
  | None -> assert_failure "fixed+datum map: expected artifacts"
  | Some map_arts ->
      assert_teaching_source_map ~label:"fixed+datum map" ~src_path
        ~filename:src_path map_arts

(* —— Fixed Signer + Validity_datum: source order must survive lowering ——
   Partitioned lowering wraps deadline outside every signer, so Signer→deadline
   and deadline→Signer collapse to the same residual. Compositional fold over
   retained located legs in source order must emit distinct UPLC for the two
   orders (runtime conjunction alone is not a sufficient check). *)

(* FAM-2: the fixed signer is a declared const spelling the frozen ben key. *)
let fixed_deadline_then_signer_source =
  {|program FixedDeadlineThenSigner;
params Context
purpose spending
const ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  require Context.Tx.SignedBy(ben);
  accept
end.|}

(* Locked twin of the deadline-first order. *)
let locked_fixed_deadline_then_signer_source =
  Printf.sprintf
    {|program FixedDeadlineThenSigner;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash =
    PaymentKeyHash('%s');
type
  VestingDatum = record
    beneficiary: PaymentKeyHash;
    deadline: Integer;
  end;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatum;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  require(SignedBy(ctx.TxInfo, ben));
  accept
end.|}
    frozen_ben_hex

let test_fixed_signer_deadline_source_order_emitted _ =
  (* Retirement disarmed: the older route admits both orders and keeps
     the verdicts on each — signer and deadline each load-bearing in
     both orders. *)
  let old_arts_signer_first =
    arts_of ~label:"Signer then deadline older route"
      fixed_signer_datum_deadline_source
  in
  let old_arts_deadline_first =
    arts_of ~label:"deadline then Signer older route"
      fixed_deadline_then_signer_source
  in
  let fx =
    Fx.Spending
      {
        tx_id = "order-ddl";
        out_index = 0;
        redeemer_int = 0;
        deadline_posix_ms = 1000;
        lovelace_have = 100;
        lovelace_need = 0;
        datum_beneficiary = "c01_beneficiary_pkh";
      }
  in
  let old_good =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:1000 fx
  in
  let old_bad_signer =
    Fx.to_script_context_data ~signatories:[ pkh_alice ] ~validity_lower:1000 fx
  in
  let old_bad_time =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:0 fx
  in
  assert_unit ~label:"older signer-first both ok" old_arts_signer_first old_good;
  assert_fail ~label:"older signer-first signer load-bearing"
    old_arts_signer_first old_bad_signer;
  assert_fail ~label:"older signer-first deadline load-bearing"
    old_arts_signer_first old_bad_time;
  assert_unit ~label:"older deadline-first both ok" old_arts_deadline_first
    old_good;
  assert_fail ~label:"older deadline-first signer load-bearing"
    old_arts_deadline_first old_bad_signer;
  assert_fail ~label:"older deadline-first deadline load-bearing"
    old_arts_deadline_first old_bad_time;
  let arts_signer_first =
    arts_of ~label:"Signer then Datum.deadline"
      locked_fixed_signer_datum_deadline_source
  in
  let arts_deadline_first =
    arts_of ~label:"Datum.deadline then Signer"
      locked_fixed_deadline_then_signer_source
  in
  let fx =
    Fx.Spending
      {
        tx_id = "order-ddl";
        out_index = 0;
        redeemer_int = 0;
        deadline_posix_ms = 1000;
        lovelace_have = 100;
        lovelace_need = 0;
        datum_beneficiary = "c01_beneficiary_pkh";
      }
  in
  let good =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:1000 fx
  in
  let bad_signer =
    Fx.to_script_context_data ~signatories:[ pkh_alice ] ~validity_lower:1000 fx
  in
  let bad_time =
    Fx.to_script_context_data ~signatories:[ key_ben ] ~validity_lower:0 fx
  in
  let encode_site text =
    let buffer = Buffer.create (String.length text * 3) in
    String.iter
      (fun c -> Printf.bprintf buffer "x%02x" (Char.code c))
      text;
    Buffer.contents buffer
  in
  let first_names_index arts ~site_substr =
    match arts.Arts.source_map_v3 with
    | None -> assert_failure "order: missing source_map_v3"
    | Some map_text -> (
        match Yojson.Safe.from_string map_text with
        | exception Yojson.Json_error msg ->
            assert_failure ("order map json: " ^ msg)
        | json ->
            let names =
              match Yojson.Safe.Util.member "names" json with
              | `List xs ->
                  List.map
                    (function
                      | `String s -> s
                      | _ -> assert_failure "order: non-string names entry")
                    xs
              | _ -> assert_failure "order: missing names array"
            in
            let needle = encode_site site_substr in
            let rec loop i = function
              | [] -> None
              | name :: rest ->
                  if contains name needle then Some i else loop (i + 1) rest
            and contains hay needle =
              let n = String.length needle in
              let len = String.length hay in
              let rec go i =
                if i + n > len then false
                else if String.sub hay i n = needle then true
                else go (i + 1)
              in
              go 0
            in
            loop 0 names)
  in
  (* FLAG (FAM-1, no locked spelling): the site-order pins name
     teaching-lowerer fragments (teaching.signer vs datum-deadline name
     order). The locked twin keeps the order-survives-lowering law: the
     two orders emit distinct UPLC (probed distinct via the product CLI
     before conversion). *)
  ignore first_names_index;
  ignore encode_site;
  assert_bool
    "Signer-then-deadline vs deadline-then-Signer must emit distinct UPLC"
    (arts_signer_first.Arts.uplc_text <> arts_deadline_first.Arts.uplc_text);
  assert_unit ~label:"signer-first both ok" arts_signer_first good;
  assert_fail ~label:"signer-first signer load-bearing" arts_signer_first
    bad_signer;
  assert_fail ~label:"signer-first deadline load-bearing" arts_signer_first
    bad_time;
  assert_unit ~label:"deadline-first both ok" arts_deadline_first good;
  assert_fail ~label:"deadline-first signer load-bearing" arts_deadline_first
    bad_signer;
  assert_fail ~label:"deadline-first deadline load-bearing" arts_deadline_first
    bad_time

(* —— Fixed Signer + bad Validity_datum: E022 must cite the invalid datum REQUIRE ——
   datum_refusal_span currently assumes a Signer_datum beneficiary prefix, so
   fixed Signer + duplicate Validity_datum can point at the valid signer.
   N1 (user decision 2026-11-03): the unlock_time spellings below are
   admitted flat compositions (field spelling is not a new leg); their
   admission tests sit with the datum-composition tests. *)

(* FAM-2: the fixed signer is a declared const spelling the frozen ben key. *)
let fixed_signer_unlock_time_validity_source =
  {|program FixedSignerUnknownValidity;
params Context
purpose spending
const ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
type VestingDatum record
  unlock_time: Integer;
end;
begin
  require Context.Tx.SignedBy(ben);
  require Context.Validity.StartsAtOrAfter(Datum.unlock_time);
  accept
end.|}

(* N1 (user decision 2026-11-03): field spelling is not a new leg — this
   flat signer-plus-validity body over the declared unlock_time field
   compiles on the shared composition path (CU-041 is the same shape
   with lockUntil spelled for its source). The admission test lives
   beside the other datum-composition tests below
   (test_fixed_signer_unlock_time_validity_admits). *)

(* FAM-2: the fixed signer is a declared const spelling the frozen ben key. *)
let fixed_signer_duplicate_validity_source =
  {|program FixedSignerDupValidity;
params Context
purpose spending
const ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(ben);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

(* FLAG (FAM-1, no locked spelling): the duplicate-validity [E022]
   refusal. The locked lowerer accepts the duplicated leg (verified: the
   locked twin of this shape compiles via the product CLI), so the E022
   class has no locked spelling. The older route keeps the precise refusal. *)
let test_fixed_signer_duplicate_validity_no_locked_spelling_flagged _ =
  assert_cli_precise ~label:"fixed Signer + duplicate Datum.deadline"
    ~code:"PASC-P5-E022" ~line:12 ~col:3 fixed_signer_duplicate_validity_source

(* —— General E022 ownership: first combination-breaking leg, not the valid Signer —— *)

(* FAM-2: the fixed signer/party are declared consts spelling the frozen ben key. *)
let fixed_signer_deadline_then_paid_source =
  {|program FixedSignerDeadlinePaid;
params Context
purpose spending
const ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(ben);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  require Context.Tx.ValuePaidToAtLeast(ben, 40);
  accept
end.|}

(* FLAG (FAM-1, no locked spelling): the deadline+paid [E022]
   refusal. The locked lowerer accepts this combination (the enrolled
   locked claim shape is exactly signer+validity+paid), so the E022
   class has no locked spelling. The older route keeps the precise refusal. *)
let test_fixed_signer_deadline_paid_no_locked_spelling_flagged _ =
  assert_cli_precise ~label:"fixed Signer+deadline then Paid"
    ~code:"PASC-P5-E022" ~line:12 ~col:3 fixed_signer_deadline_then_paid_source

(* FAM-2: the fixed signer is a declared const spelling the frozen ben key. *)
let fixed_signer_then_signer_datum_deadline_source =
  {|program FixedSignerPlusSignerDatum;
params Context
purpose spending
const ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
type VestingDatum record
  beneficiary: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(ben);
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

(* FLAG (FAM-1, no locked spelling): the signer+signer_datum [E022]
   refusal. The locked lowerer accepts stacked signer legs (verified:
   the locked twin of this shape compiles via the product CLI), so the
   E022 class has no locked spelling. The older-route spelling keeps the
   precise refusal. *)
let test_fixed_signer_then_signer_datum_no_locked_spelling_flagged _ =
  assert_cli_precise ~label:"fixed Signer then Signer_datum+deadline"
    ~code:"PASC-P5-E022" ~line:11 ~col:3
    fixed_signer_then_signer_datum_deadline_source

(* Unlowerable Redeemer.Sha256 digest must keep a located refusal on the
   REQUIRE. Locked twin: [Sha256Of(ctx.TxInfo, ctx.Redeemer, 'x')] refuses
   with [PASC-EP-E008] at line 6 (measured via the product CLI before
   conversion); the E022 class has no locked spelling. *)
let bad_redeemer_sha256_source =
  {|program BadSha256;
params Context
purpose spending
begin
  require Context.Redeemer.Sha256("x");
  accept
end.|}

let locked_bad_redeemer_sha256_source =
  {|program BadSha256;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(Sha256Of(ctx.TxInfo, ctx.Redeemer, 'x'));
  accept
end.|}

let test_bad_redeemer_sha256_refused_at_require _ =
  (* Retirement disarmed: the older route keeps its precise E022 refusal
     at the REQUIRE (the locked twin refuses with PASC-EP-E008). *)
  assert_cli_precise ~label:"Redeemer.Sha256 odd hex older route"
    ~code:"PASC-P5-E022" ~line:5 ~col:3 bad_redeemer_sha256_source;
  let out = compile locked_bad_redeemer_sha256_source in
  assert_equal ~msg:"odd digest: no artifacts" None
    out.Cabol_backend.Compile.artifacts;
  let matching =
    List.filter
      (fun (d : Diag.t) ->
        d.Diag.severity = Diag.Error
        && String.equal d.Diag.code "PASC-EP-E008")
      out.Cabol_backend.Compile.diagnostics
  in
  assert_bool "odd digest: E008 present" (matching <> []);
  List.iter
    (fun (d : Diag.t) ->
      match d.Diag.primary with
      | None -> assert_failure "odd digest: missing primary span"
      | Some loc ->
          assert_equal ~msg:"odd digest: line" 6 loc.Diag.line_start)
    matching;
  assert_bool "odd digest: names the digest"
    (List.exists
       (fun (d : Diag.t) ->
         contains_substring d.Diag.message "\"x\""
         || contains_substring d.Diag.message "'x'")
       out.Cabol_backend.Compile.diagnostics)

(* Locked minting-accept twin for the source-map law: no datum legs,
   SpendingScript cast only. *)
let locked_teaching_map_source =
  {|program TeachMap;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  accept
end.|}

let test_teaching_source_map_filename_and_uplc _ =
  (* Retirement disarmed: the older-route spellings publish the same
     filename-provenance map law as the locked twins (validated below);
     the locked twin blocks keep their own map assertions. *)
  let dir = Filename.temp_dir "purpose_teach_map_" "" in
  let old_src_path = Filename.concat dir "TeachMapOld.pascard" in
  let old_uplc = Filename.concat dir "TeachMapOld.uplc" in
  write_bin old_src_path teaching_map_source;
  let old_out =
    Cabol_pascard.Pascard.compile_file ~output_file:old_uplc old_src_path
  in
  (match old_out.Cabol_backend.Compile.artifacts with
  | None ->
      assert_failure
        ("older teaching map: no artifacts; "
        ^ String.concat "; "
            (List.map Diag.to_string old_out.Cabol_backend.Compile.diagnostics))
  | Some old_arts ->
      assert_teaching_source_map ~label:"older teaching minting map"
        ~src_path:old_src_path ~filename:old_src_path old_arts);
  let old_datum_path = Filename.concat dir "DatumShortcutOld.pascard" in
  let old_datum_uplc = Filename.concat dir "DatumShortcutOld.uplc" in
  write_bin old_datum_path datum_shortcut_map_source;
  let old_datum_out =
    Cabol_pascard.Pascard.compile_file ~output_file:old_datum_uplc
      old_datum_path
  in
  (match old_datum_out.Cabol_backend.Compile.artifacts with
  | None ->
      assert_failure
        ("older datum shortcut map: no artifacts; "
        ^ String.concat "; "
            (List.map Diag.to_string
               old_datum_out.Cabol_backend.Compile.diagnostics))
  | Some old_datum_arts ->
      assert_teaching_source_map ~label:"older datum shortcut map"
        ~src_path:old_datum_path ~filename:old_datum_path old_datum_arts;
      let old_map_text = Option.get old_datum_arts.Arts.source_map_v3 in
      assert_bool "older datum map must not cite fake datum-bound filename"
        (not
           (String.equal (map_sources_json old_map_text)
              "pascard-datum-bound.pascard")));
  let src_path = Filename.concat dir "TeachMap.pascard" in
  let uplc = Filename.concat dir "TeachMap.uplc" in
  write_bin src_path locked_teaching_map_source;
  let out =
    Cabol_pascard.Pascard.compile_file ~output_file:uplc src_path
  in
  (match out.Cabol_backend.Compile.artifacts with
  | None ->
      assert_failure
        ("teaching map: no artifacts; "
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))
  | Some arts ->
      assert_teaching_source_map ~label:"teaching minting map" ~src_path
        ~filename:src_path arts;
      assert_bool "teaching map: pretty UPLC non-empty"
        (String.length arts.Arts.uplc_text > 0));
  (* Datum shortcut must also publish real provenance, not the fake
     pascard-datum-bound.pascard theater. *)
  let datum_path = Filename.concat dir "DatumShortcut.pascard" in
  let datum_uplc = Filename.concat dir "DatumShortcut.uplc" in
  write_bin datum_path locked_datum_shortcut_source;
  let datum_out =
    Cabol_pascard.Pascard.compile_file ~output_file:datum_uplc datum_path
  in
  match datum_out.Cabol_backend.Compile.artifacts with
  | None ->
      assert_failure
        ("datum shortcut map: no artifacts; "
        ^ String.concat "; "
            (List.map Diag.to_string
               datum_out.Cabol_backend.Compile.diagnostics))
  | Some arts ->
      assert_teaching_source_map ~label:"datum shortcut map" ~src_path:datum_path
        ~filename:datum_path arts;
      let map_text = Option.get arts.Arts.source_map_v3 in
      assert_bool "datum map must not cite fake datum-bound filename"
        (not
           (String.equal (map_sources_json map_text)
              "pascard-datum-bound.pascard"));
      (* FLAG (FAM-1, no locked spelling): the stable-name and
         purpose-guard-count pins above named teaching-lowerer fragments
         (datum-beneficiary/signer-bound/datum-deadline/validity-bound at
         exact lines, purpose-guard O3 count 251). The locked map uses its
         own sites; the validity + filename-provenance law is kept above. *)
      ()

let test_source_purpose_authoritative_over_api _ =
  (* Declared minting must win over API Spending. *)
  let declared =
    V2.compile_source
      ~purpose:(Some Cabol_kernel.Script_context.Spending)
      ~filename:"SrcMint.pascard" minting_accept_source
  in
  (match declared.Cabol_backend.Compile.artifacts with
  | None -> assert_failure "declared minting: expected artifacts"
  | Some arts ->
      assert_fail ~label:"declared minting rejects Spending despite API"
        arts (spending_ctx ());
      assert_unit ~label:"declared minting accepts Minting" arts
        (minting_ctx ()));
  (* Omitted source purpose may be filled by API Minting. *)
  let omitted_src =
    {|program ApiFillMint;
params Context
begin
  accept
end.|}
  in
  let filled =
    V2.compile_source
      ~purpose:(Some Cabol_kernel.Script_context.Minting)
      ~filename:"ApiFillMint.pascard" omitted_src
  in
  match filled.Cabol_backend.Compile.artifacts with
  | None -> assert_failure "API-filled minting: expected artifacts"
  | Some arts ->
      assert_fail ~label:"API-filled minting rejects Spending" arts
        (spending_ctx ());
      assert_unit ~label:"API-filled minting accepts Minting" arts
        (minting_ctx ())

let run_pascard_cli ~cli ~args ~stdout_path ~stderr_path =
  let cmd =
    Printf.sprintf "%s %s >%s 2>%s" (Filename.quote cli)
      (String.concat " " (List.map Filename.quote args))
      (Filename.quote stdout_path) (Filename.quote stderr_path)
  in
  Sys.command cmd

module Atomic = Pascard_cli_support.Cli_atomic_publish

(** Injected-[fs_ops] mutants: allocation / backup-2 / publish-2 each return
    [Error] exactly once with destinations preserved and no leftover temps. *)
let test_atomic_publish_injected_failures _ =
  let base = Atomic.default_ops in
  let dir = Filename.temp_dir "atomic_pub_mut_" "" in
  let uplc = Filename.concat dir "pair.uplc" in
  let map = uplc ^ ".map" in
  let sentinel_uplc = "ORIG-UPLC\n" in
  let sentinel_map = "ORIG-MAP\n" in
  let leftover_temps () =
    let contains hay needle =
      let n = String.length needle in
      let len = String.length hay in
      let rec loop i =
        if i + n > len then false
        else if String.sub hay i n = needle then true
        else loop (i + 1)
      in
      loop 0
    in
    Array.to_list (Sys.readdir dir)
    |> List.filter (fun name ->
           let lower = String.lowercase_ascii name in
           contains lower "pascard-stage-" || contains lower "pascard-bak-")
  in
  let assert_preserved ~label =
    assert_equal ~msg:(label ^ ": uplc preserved") sentinel_uplc (read_bin uplc);
    assert_equal ~msg:(label ^ ": map preserved") sentinel_map (read_bin map);
    assert_equal ~msg:(label ^ ": no leftover stage/bak") [] (leftover_temps ())
  in
  (* —— Allocation failure on the 3rd unique_path: prior temps released —— *)
  write_bin uplc sentinel_uplc;
  write_bin map sentinel_map;
  let alloc_n = ref 0 in
  let alloc_ops =
    {
      base with
      unique_path =
        (fun ~dir ~prefix ->
          incr alloc_n;
          if !alloc_n = 3 then
            raise (Sys_error "injected: unique_path allocation failure")
          else base.unique_path ~dir ~prefix);
    }
  in
  (match
     Atomic.publish_uplc_map_pair ~ops:alloc_ops ~uplc_path:uplc
       ~uplc_text:"NEW-UPLC\n" ~map_json:"NEW-MAP\n" ()
   with
  | Ok () -> assert_failure "allocation mutant: expected Error"
  | Error msg ->
      assert_bool "allocation mutant: message mentions injected"
        (try
           ignore (Str.search_forward (Str.regexp_string "injected") msg 0);
           true
         with Not_found -> false));
  assert_preserved ~label:"allocation mutant";
  assert_equal ~msg:"allocation mutant: stopped at 3rd reserve" 3 !alloc_n;
  (* —— Backup-2 rename failure after UPLC was moved aside —— *)
  write_bin uplc sentinel_uplc;
  write_bin map sentinel_map;
  let rename_n = ref 0 in
  let bak2_ops =
    {
      base with
      rename =
        (fun src dst ->
          incr rename_n;
          (* take_backup calls: (1) uplc→bak, (2) map→bak — fail the second. *)
          if !rename_n = 2 then
            raise (Sys_error "injected: backup-2 rename failure")
          else base.rename src dst);
    }
  in
  (match
     Atomic.publish_uplc_map_pair ~ops:bak2_ops ~uplc_path:uplc
       ~uplc_text:"NEW-UPLC\n" ~map_json:"NEW-MAP\n" ()
   with
  | Ok () -> assert_failure "backup-2 mutant: expected Error"
  | Error msg ->
      assert_bool "backup-2 mutant: message mentions injected"
        (try
           ignore (Str.search_forward (Str.regexp_string "backup-2") msg 0);
           true
         with Not_found -> false));
  assert_preserved ~label:"backup-2 mutant";
  (* —— Publish-2 rename failure after UPLC published —— *)
  write_bin uplc sentinel_uplc;
  write_bin map sentinel_map;
  let pub_rename_n = ref 0 in
  let pub2_ops =
    {
      base with
      rename =
        (fun src dst ->
          incr pub_rename_n;
          (* (1) uplc bak, (2) map bak, (3) stage→uplc, (4) stage→map — fail 4. *)
          if !pub_rename_n = 4 then
            raise (Sys_error "injected: publish-2 rename failure")
          else base.rename src dst);
    }
  in
  (match
     Atomic.publish_uplc_map_pair ~ops:pub2_ops ~uplc_path:uplc
       ~uplc_text:"NEW-UPLC\n" ~map_json:"NEW-MAP\n" ()
   with
  | Ok () -> assert_failure "publish-2 mutant: expected Error"
  | Error msg ->
      assert_bool "publish-2 mutant: message mentions injected"
        (try
           ignore (Str.search_forward (Str.regexp_string "publish-2") msg 0);
           true
         with Not_found -> false));
  assert_preserved ~label:"publish-2 mutant"

let test_cli_source_map_atomic_publish _ =
  let dir = Filename.temp_dir "purpose_cli_map_" "" in
  let src_path = Filename.concat dir "TeachMap.pascard" in
  let uplc = Filename.concat dir "out.uplc" in
  let map = uplc ^ ".map" in
  let stdout_path = Filename.concat dir "stdout.txt" in
  let stderr_path = Filename.concat dir "stderr.txt" in
  let sentinel_uplc = "SENTINEL-UPLC-UNCHANGED\n" in
  let sentinel_map = "SENTINEL-MAP-UNCHANGED\n" in
  let cli = pascard_cli () in
  if not (Sys.file_exists cli) then
    assert_failure
      "pascard_main.exe not built — the test stanza injects this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  (* —— Success path: teaching --source-map writes UPLC+map together —— *)
  (* Retirement disarmed: the older-route TeachMap spelling admits on
     the product CLI (exit 0 with a validating map pair) alongside the
     locked twin, which keeps the atomic-publish law. *)
  let old_src = Filename.concat dir "TeachMapOld.pascard" in
  let old_uplc = Filename.concat dir "old_out.uplc" in
  let old_map = old_uplc ^ ".map" in
  write_bin old_src teaching_map_source;
  write_bin old_uplc sentinel_uplc;
  write_bin old_map sentinel_map;
  write_bin stdout_path "STALE-STDOUT\n";
  write_bin stderr_path "";
  let old_status =
    run_pascard_cli ~cli
      ~args:[ "compile"; old_src; "-o"; old_uplc; "--source-map" ]
      ~stdout_path ~stderr_path
  in
  assert_equal ~msg:"older TeachMap --source-map exit 0" 0 old_status;
  assert_map_matches_uplc ~label:"older TeachMap pair" ~uplc_text:(read_bin old_uplc)
    (read_bin old_map);
  write_bin src_path locked_teaching_map_source;
  write_bin uplc sentinel_uplc;
  write_bin map sentinel_map;
  write_bin stdout_path "";
  write_bin stderr_path "";
  let status =
    run_pascard_cli ~cli
      ~args:[ "compile"; src_path; "-o"; uplc; "--source-map" ]
      ~stdout_path ~stderr_path
  in
  assert_equal ~msg:"CLI teaching --source-map exit 0" 0 status;
  let uplc_text = read_bin uplc in
  let map_text = read_bin map in
  assert_bool "CLI wrote UPLC (not sentinel)" (uplc_text <> sentinel_uplc);
  assert_bool "CLI wrote map (not sentinel)" (map_text <> sentinel_map);
  assert_map_matches_uplc ~label:"CLI teaching pair" ~uplc_text map_text;
  (match Envelope.validate_source_map_v3 (String.trim map_text) with
  | Error message -> assert_failure ("CLI map envelope: " ^ message)
  | Ok metrics ->
      assert_bool "CLI map has segments"
        (metrics.Envelope.decoded_vlq_segments > 0));
  (* —— Failure atomicity: real CLI against a proven public mapless route ——
     (legacy Wirth always_accept is not currently accepted by compile_file;
      the residual always-accept line form is the lasting mapless public
      route: artifacts present, source_map_v3=None.) *)
  let mapless_src = Filename.concat dir "MaplessAccept.pascard" in
  let mapless_uplc = Filename.concat dir "mapless.uplc" in
  let mapless_map = mapless_uplc ^ ".map" in
  write_bin mapless_src mapless_public_line_source;
  let pre =
    Cabol_pascard.Pascard.compile_file ~output_file:mapless_uplc mapless_src
  in
  assert_bool "retired mapless line DSL is a public v2 error"
    (Diag.has_error pre.Cabol_backend.Compile.diagnostics);
  assert_equal ~msg:"retired mapless line DSL has no public artifacts" None
    pre.Cabol_backend.Compile.artifacts;
  write_bin mapless_uplc sentinel_uplc;
  write_bin mapless_map sentinel_map;
  write_bin stdout_path "STALE-STDOUT\n";
  write_bin stderr_path "";
  let fail_status =
    run_pascard_cli ~cli
      ~args:[ "compile"; mapless_src; "-o"; mapless_uplc; "--source-map" ]
      ~stdout_path ~stderr_path
  in
  assert_bool "CLI mapless --source-map: nonzero exit" (fail_status <> 0);
  assert_equal ~msg:"CLI mapless: success stdout empty (no stamp/ok)" ""
    (read_bin stdout_path);
  assert_equal ~msg:"CLI mapless: uplc sentinel preserved" sentinel_uplc
    (read_bin mapless_uplc);
  assert_equal ~msg:"CLI mapless: map sentinel preserved" sentinel_map
    (read_bin mapless_map);
  (* —— Map I/O failure: .map path is a directory; stage/rollback must keep
     existing UPLC/map sentinels and leave success stdout empty. —— *)
  let io_src = Filename.concat dir "IoFail.pascard" in
  let io_uplc = Filename.concat dir "iofail.uplc" in
  let io_map = io_uplc ^ ".map" in
  write_bin io_src locked_teaching_map_source;
  write_bin io_uplc sentinel_uplc;
  (try Unix.mkdir io_map 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ());
  assert_bool "map destination is a directory" (Sys.is_directory io_map);
  write_bin stdout_path "STALE-STDOUT\n";
  write_bin stderr_path "";
  let io_status =
    run_pascard_cli ~cli
      ~args:[ "compile"; io_src; "-o"; io_uplc; "--source-map" ]
      ~stdout_path ~stderr_path
  in
  assert_bool "CLI map-dir --source-map: nonzero exit" (io_status <> 0);
  assert_equal ~msg:"CLI map-dir: success stdout empty" "" (read_bin stdout_path);
  assert_equal ~msg:"CLI map-dir: uplc sentinel preserved" sentinel_uplc
    (read_bin io_uplc);
  assert_bool "CLI map-dir: map path still a directory" (Sys.is_directory io_map);
  (* —— Law 6: diagnostic failures keep stdout empty for every stub combo —— *)
  (* Retirement disarmed: the older-route BadStartsAfter spelling keeps
     its precise E022 refusal; Law 6 keeps a genuine diagnostic failure
     via the locked twin, which refuses with [PASC-EP-E008]. *)
  assert_cli_precise ~label:"Law 6 BadStartsAfter older route"
    ~code:"PASC-P5-E022" ~line:4 ~col:3
    {|program BadStartsAfter;
params Context
begin
  require Context.Validity.StartsAfter(1);
  accept
end.|};
  let bad_src = Filename.concat dir "BadDigest.pascard" in
  write_bin bad_src locked_bad_redeemer_sha256_source;
  let run_fail_silent ~label args =
    let bad_uplc = Filename.concat dir (label ^ ".uplc") in
    let bad_map = bad_uplc ^ ".map" in
    write_bin bad_uplc sentinel_uplc;
    write_bin bad_map sentinel_map;
    write_bin stdout_path "STALE-STDOUT\n";
    write_bin stderr_path "";
    let status =
      run_pascard_cli ~cli
        ~args:("compile" :: bad_src :: "-o" :: bad_uplc :: args)
        ~stdout_path ~stderr_path
    in
    assert_bool (label ^ ": nonzero exit") (status <> 0);
    assert_equal ~msg:(label ^ ": stdout empty") "" (read_bin stdout_path);
    assert_equal ~msg:(label ^ ": uplc sentinel") sentinel_uplc
      (read_bin bad_uplc);
    assert_equal ~msg:(label ^ ": map sentinel") sentinel_map (read_bin bad_map)
  in
  run_fail_silent ~label:"cost-report" [ "--cost-report" ];
  run_fail_silent ~label:"blueprint" [ "--blueprint" ];
  run_fail_silent ~label:"cost+blueprint" [ "--cost-report"; "--blueprint" ];
  run_fail_silent ~label:"source-map" [ "--source-map" ];
  run_fail_silent ~label:"source-map+cost"
    [ "--source-map"; "--cost-report" ];
  (* Unique stage/backup temps must not linger after success or rollback. *)
  let leftover_stage_or_bak =
    let contains hay needle =
      let n = String.length needle in
      let len = String.length hay in
      let rec loop i =
        if i + n > len then false
        else if String.sub hay i n = needle then true
        else loop (i + 1)
      in
      loop 0
    in
    Array.to_list (Sys.readdir dir)
    |> List.filter (fun name ->
           let lower = String.lowercase_ascii name in
           Filename.check_suffix lower ".pascard-stage"
           || Filename.check_suffix lower ".pascard-bak"
           || contains lower "pascard-stage-"
           || contains lower "pascard-bak-")
  in
  assert_equal ~msg:"CLI left no stage/bak temps" [] leftover_stage_or_bak

(* —— 8c. DEF-H-01 (decision D-6): datum shortcut indices resolve from the
   declared record, not hardcoded 0/1 —— *)

let datum_swapped_record_source =
  {|program DatumSwapped;
params Context
purpose spending
type VestingDatum record
  deadline: Integer;
  beneficiary: PaymentKeyHash;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

let datum_extra_field_source =
  {|program DatumExtraField;
params Context
purpose spending
type VestingDatum record
  beneficiary: PaymentKeyHash;
  extra: Integer;
  deadline: Integer;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.|}

module U = Cabol_uplc.Uplc_ast

(** Rebuild the spending ScriptContext with a datum whose fields are laid out
    exactly as [fields] (the fixture helper always encodes
    [Constr 0 [B beneficiary; I deadline]]). *)
let datum_ctx_with_fields fields ~signatories ~validity_lower =
  let base =
    Fx.to_script_context_data ~signatories ~validity_lower
      ~output_addrs:[ (pkh_ben, 40) ]
      (Fx.Spending
         {
           tx_id = "datum-indices";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 1000;
           lovelace_have = 100;
           lovelace_need = 0;
           datum_beneficiary = pkh_ben;
         })
  in
  match base with
  | U.Constr
      ( ctx_tag,
        [ txinfo; redeemer;
          U.Constr (si_tag, [ out_ref; U.Constr (_just_tag, [ _ ]) ]) ] ) ->
      U.Constr
        ( ctx_tag,
          [
            txinfo;
            redeemer;
            U.Constr
              ( si_tag,
                [ out_ref; U.Constr (Z.zero, [ U.Constr (Z.zero, fields) ]) ] );
          ] )
  | _ -> assert_failure "fixture: expected spending ScriptContext shape"

(* Locked twin: swapped declaration order behind casts. The beneficiary
   is read, so the battery carries decoded 28-byte keys. *)
let locked_datum_swapped_record_source =
  {|program DatumSwapped;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VestingDatum = record
    deadline: Integer;
    beneficiary: PaymentKeyHash;
  end;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatum;
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  accept
end.|}

let test_datum_swapped_record_reads_declared_indices _ =
  (* Retirement disarmed: the older route admits the swapped record and
     keeps the verdicts — indices resolve from the declared order. *)
  let old_arts =
    arts_of ~label:"datum swapped record older route"
      datum_swapped_record_source
  in
  let fields deadline beneficiary =
    [ U.I (Z.of_int deadline); U.B (Bytes.of_string beneficiary) ]
  in
  assert_unit ~label:"older swapped record accepts the intended datum shape"
    old_arts
    (datum_ctx_with_fields (fields 1000 key_ben) ~signatories:[ key_ben ]
       ~validity_lower:1000);
  assert_fail ~label:"older swapped record rejects wrong beneficiary bytes"
    old_arts
    (datum_ctx_with_fields (fields 1000 key_alice) ~signatories:[ key_ben ]
       ~validity_lower:1000);
  assert_fail ~label:"older swapped record rejects before the real deadline"
    old_arts
    (datum_ctx_with_fields (fields 2000 key_ben) ~signatories:[ key_ben ]
       ~validity_lower:1000);
  let arts =
    arts_of ~label:"datum swapped record" locked_datum_swapped_record_source
  in
  (* Record order (deadline; beneficiary): field 0 is the Integer deadline,
     field 1 the PaymentKeyHash beneficiary. *)
  let fields deadline beneficiary =
    [ U.I (Z.of_int deadline); U.B (Bytes.of_string beneficiary) ]
  in
  assert_unit ~label:"swapped record accepts the intended datum shape" arts
    (datum_ctx_with_fields (fields 1000 key_ben) ~signatories:[ key_ben ]
       ~validity_lower:1000);
  assert_fail ~label:"swapped record rejects wrong beneficiary bytes" arts
    (datum_ctx_with_fields (fields 1000 key_alice) ~signatories:[ key_ben ]
       ~validity_lower:1000);
  assert_fail ~label:"swapped record rejects before the real deadline" arts
    (datum_ctx_with_fields (fields 2000 key_ben) ~signatories:[ key_ben ]
       ~validity_lower:1000)

(* Locked twin: three-field record behind casts. *)
let locked_datum_extra_field_source =
  {|program DatumExtraField;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VestingDatum = record
    beneficiary: PaymentKeyHash;
    extra: Integer;
    deadline: Integer;
  end;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatum;
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  accept
end.|}

let test_datum_extra_field_reads_real_deadline _ =
  (* Retirement disarmed: the older route admits the extra-field record
     and keeps the verdicts — the real deadline gates, never the extra
     field. *)
  let old_arts =
    arts_of ~label:"datum extra field older route" datum_extra_field_source
  in
  let fields deadline extra beneficiary =
    [
      U.B (Bytes.of_string beneficiary);
      U.I (Z.of_int extra);
      U.I (Z.of_int deadline);
    ]
  in
  assert_fail ~label:"older extra field never substitutes for the deadline"
    old_arts
    (datum_ctx_with_fields (fields 1000 500 key_ben) ~signatories:[ key_ben ]
       ~validity_lower:500);
  assert_unit ~label:"older real deadline field gates acceptance" old_arts
    (datum_ctx_with_fields (fields 1000 500 key_ben) ~signatories:[ key_ben ]
       ~validity_lower:1000);
  assert_fail ~label:"older wrong signer still rejected with extra field"
    old_arts
    (datum_ctx_with_fields (fields 1000 500 key_alice) ~signatories:[ key_ben ]
       ~validity_lower:1000);
  let arts =
    arts_of ~label:"datum extra field" locked_datum_extra_field_source
  in
  (* 3-field record: deadline lives at index 2; the middle [extra] field must
     never be read as the deadline (the old hardcode read index 1 → fail-open
     whenever extra satisfied the validity gate). *)
  let fields deadline extra beneficiary =
    [
      U.B (Bytes.of_string beneficiary);
      U.I (Z.of_int extra);
      U.I (Z.of_int deadline);
    ]
  in
  assert_fail ~label:"extra field never substitutes for the deadline" arts
    (datum_ctx_with_fields (fields 1000 500 key_ben) ~signatories:[ key_ben ]
       ~validity_lower:500);
  assert_unit ~label:"real deadline field gates acceptance" arts
    (datum_ctx_with_fields (fields 1000 500 key_ben) ~signatories:[ key_ben ]
       ~validity_lower:1000);
  assert_fail ~label:"wrong signer still rejected with extra field" arts
    (datum_ctx_with_fields (fields 1000 500 key_alice) ~signatories:[ key_ben ]
       ~validity_lower:1000)

(* N1 (user decision 2026-11-03): field spelling is not a new leg. These
   two flat signer-plus-validity bodies over the declared unlock_time
   field compile on the shared composition path (CU-041/CU-050 are the
   same shapes with lockUntil/for_how_long spelled for their sources);
   the pre-N1 suite pinned them as E022 refusals. *)
(* Locked twin: single-field unlock_time record behind casts. *)
let locked_fixed_signer_unlock_time_validity_source =
  Printf.sprintf
    {|program FixedSignerUnknownValidity;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash =
    PaymentKeyHash('%s');
type
  VestingDatum = record
    unlock_time: Integer;
  end;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatum;
  require(SignedBy(ctx.TxInfo, ben));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.unlock_time));
  accept
end.|}
    frozen_ben_hex

let test_fixed_signer_unlock_time_validity_admits _ =
  (* Retirement disarmed: the older route admits the unlock_time
     composition and keeps the verdicts. *)
  let old_arts =
    arts_of ~label:"fixed signer + datum unlock_time older route"
      fixed_signer_unlock_time_validity_source
  in
  assert_unit ~label:"older signer + bound met accepts" old_arts
    (datum_ctx_with_fields
       [ U.I (Z.of_int 1000) ]
       ~signatories:[ key_ben ] ~validity_lower:1000);
  assert_fail ~label:"older below bound rejects" old_arts
    (datum_ctx_with_fields
       [ U.I (Z.of_int 1000) ]
       ~signatories:[ key_ben ] ~validity_lower:999);
  assert_fail ~label:"older wrong key rejects" old_arts
    (datum_ctx_with_fields
       [ U.I (Z.of_int 1000) ]
       ~signatories:[ key_alice ] ~validity_lower:1000);
  let arts =
    arts_of ~label:"fixed signer + datum unlock_time"
      locked_fixed_signer_unlock_time_validity_source
  in
  assert_unit ~label:"signer + bound met accepts" arts
    (datum_ctx_with_fields
       [ U.I (Z.of_int 1000) ]
       ~signatories:[ key_ben ] ~validity_lower:1000);
  assert_fail ~label:"below bound rejects" arts
    (datum_ctx_with_fields
       [ U.I (Z.of_int 1000) ]
       ~signatories:[ key_ben ] ~validity_lower:999);
  assert_fail ~label:"wrong key rejects" arts
    (datum_ctx_with_fields
       [ U.I (Z.of_int 1000) ]
       ~signatories:[ key_alice ] ~validity_lower:1000)

(* Locked twin: two-field record with the unlock_time spell. *)
let locked_datum_unlock_time_validity_source =
  {|program DatumUnknownValidity;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VestingDatum = record
    beneficiary: PaymentKeyHash;
    unlock_time: Integer;
  end;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatum;
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.unlock_time));
  accept
end.|}

let test_datum_unlock_time_validity_admits _ =
  (* Retirement disarmed: the older route admits the unlock_time
     composition and keeps the verdicts. *)
  let old_arts =
    arts_of ~label:"datum signer + datum unlock_time older route"
      datum_unlock_time_validity_source
  in
  assert_unit ~label:"older signer + bound met accepts" old_arts
    (datum_ctx_with_fields
       [ U.B (Bytes.of_string key_ben); U.I (Z.of_int 1000) ]
       ~signatories:[ key_ben ] ~validity_lower:1000);
  assert_fail ~label:"older below bound rejects" old_arts
    (datum_ctx_with_fields
       [ U.B (Bytes.of_string key_ben); U.I (Z.of_int 1000) ]
       ~signatories:[ key_ben ] ~validity_lower:999);
  assert_fail ~label:"older wrong key rejects" old_arts
    (datum_ctx_with_fields
       [ U.B (Bytes.of_string key_ben); U.I (Z.of_int 1000) ]
       ~signatories:[ key_alice ] ~validity_lower:1000);
  let arts =
    arts_of ~label:"datum signer + datum unlock_time"
      locked_datum_unlock_time_validity_source
  in
  assert_unit ~label:"signer + bound met accepts" arts
    (datum_ctx_with_fields
       [ U.B (Bytes.of_string key_ben); U.I (Z.of_int 1000) ]
       ~signatories:[ key_ben ] ~validity_lower:1000);
  assert_fail ~label:"below bound rejects" arts
    (datum_ctx_with_fields
       [ U.B (Bytes.of_string key_ben); U.I (Z.of_int 1000) ]
       ~signatories:[ key_ben ] ~validity_lower:999);
  assert_fail ~label:"wrong key rejects" arts
    (datum_ctx_with_fields
       [ U.B (Bytes.of_string key_ben); U.I (Z.of_int 1000) ]
       ~signatories:[ key_alice ] ~validity_lower:1000)

let test_datum_shortcut_check_agrees_with_compile _ =
  (* pascard check and pascard compile must agree on the exact shortcut:
     both admit when the declared record resolves both fields. The locked
     twin checks and compiles clean; the older spelling now checks and
     compiles clean on the live older route too. *)
  let old_diags = Cabol_pascard.Pascard.check_source datum_swapped_record_source in
  assert_bool "check admits older swapped-order record (no errors)"
    (not
       (List.exists
          (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
          old_diags));
  let old_out = Cabol_pascard.Pascard.compile_source datum_swapped_record_source in
  assert_bool "compile produces artifacts for older swapped-order record"
    (match old_out.Cabol_backend.Compile.artifacts with Some _ -> true | None -> false);
  let diags =
    Cabol_pascard.Pascard.check_source locked_datum_swapped_record_source
  in
  assert_bool "check admits swapped-order record (no errors)"
    (not
       (List.exists
          (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
          diags));
  let out =
    Cabol_pascard.Pascard.compile_source locked_datum_swapped_record_source
  in
  assert_bool "compile produces artifacts for swapped-order record"
    (match out.Cabol_backend.Compile.artifacts with Some _ -> true | None -> false)

let test_datum_shortcut_without_unique_record_refused _ =
  (* D-6 backstop: with no unique declared record the shortcut must refuse
     with a located diagnostic instead of assuming indices 0/1. *)
  let parsed =
    match Cabol_pascard.Canonical_v2.parse datum_swapped_record_source with
    | Ok parsed -> parsed
    | Error error ->
        assert_failure
          ("parse should succeed: "
          ^ Cabol_pascard.Surface_bridge.error_to_string error)
  in
  let typed_bare =
    {
      parsed.Cabol_pascard.Canonical_v2.typed with
      Cabol_pascard.V2_teaching.P.records = [];
    }
  in
  let diags =
    Cabol_pascard.Canonical_v2.check_typed ~source:datum_swapped_record_source
      typed_bare
  in
  assert_bool
    "check refuses the datum shortcut without a declared record"
    (List.exists
       (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
       diags);
  let out =
    Cabol_pascard.Canonical_v2.compile_typed ~source:datum_swapped_record_source
      typed_bare
  in
  assert_equal ~msg:"compile refuses without a declared record" None
    out.Cabol_backend.Compile.artifacts

(* —— ADDENDUM 6(3): purpose-cast refusal —— *)
(* A program that uses a purpose-specific leg without casting its
   purpose is a located compile error naming the needed cast — never
   a silent runtime leg-false. One cell per purpose-bound leg, plus
   the wrong-cast and connective cases and compiling controls. *)
let assert_needs_cast ~label ~line ~cast src =
  let out = compile src in
  assert_bool
    (label ^ ": must report an error")
    (Diag.has_error out.Cabol_backend.Compile.diagnostics);
  let matches =
    List.filter
      (fun (d : Diag.t) -> String.equal d.Diag.code "PASC-EP-E008")
      out.Cabol_backend.Compile.diagnostics
  in
  assert_bool
    (label ^ ": must carry [PASC-EP-E008]; got ["
    ^ String.concat "; "
        (List.map
           (fun (d : Diag.t) -> d.Diag.code)
           out.Cabol_backend.Compile.diagnostics)
    ^ "]")
    (matches <> []);
  assert_bool
    (label ^ ": must name " ^ cast)
    (List.exists
       (fun (d : Diag.t) -> contains_substring d.Diag.message cast)
       matches);
  assert_bool
    (label ^ ": must locate the leg at line " ^ string_of_int line)
    (List.exists
       (fun (d : Diag.t) ->
         match d.Diag.primary with
         | Some primary -> primary.Diag.line_start = line
         | None -> false)
       matches)

let test_purpose_cast_refusal _ =
  let key = frozen_ben_hex in
  let key2 = frozen_alice_hex in
  let key3 = frozen_carol_hex in
  let txid = txid_a_hex in
  let flat leg =
    Printf.sprintf
      {|program NoCast63;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(%s);
  accept
end.|}
      leg
  in
  let keyed leg =
    Printf.sprintf
      {|program NoCast63;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  k: PaymentKeyHash = PaymentKeyHash('%s');
begin
  require(%s);
  accept
end.|}
      key leg
  in
  let keyed3 leg =
    Printf.sprintf
      {|program NoCast63;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  a: PaymentKeyHash = PaymentKeyHash('%s');
  b: PaymentKeyHash = PaymentKeyHash('%s');
  c: PaymentKeyHash = PaymentKeyHash('%s');
begin
  require(%s);
  accept
end.|}
      key key2 key3 leg
  in
  let mint = "as PlutusV3.MintingScript"
  and reward = "as PlutusV3.RewardingScript"
  and cert = "as PlutusV3.CertifyingScript"
  and vote = "as PlutusV3.VotingScript"
  and prop = "as PlutusV3.ProposingScript"
  and spend = "as PlutusV3.SpendingScript" in
  List.iter
    (fun (label, line, cast, src) -> assert_needs_cast ~label ~line ~cast src)
    [
      ("mints-one", 6, mint, flat "MintsExactlyOne(ctx.TxInfo)");
      (* NOTE: the explicit-key mint legs (MintsAssetAtLeast/
         MintsAssetExactly) stay purpose-free under ADDENDUM 6(3):
         their walks read explicit mint entries on any ScriptInfo,
         and the older value route hard-gates Spending, so a Minting
         cast would make old/twin verdict agreement impossible. *)
      ( "authority",
        6,
        mint,
        flat
          (Printf.sprintf "AuthoritySpent(ctx.TxInfo, '%s', 0)" txid) );
      ( "withdraws-from",
        8,
        reward,
        keyed "WithdrawsFrom(ctx.TxInfo, k)" );
      ( "withdraws-at-least",
        8,
        reward,
        keyed "WithdrawsAtLeast(ctx.TxInfo, k, 1)" );
      ( "reward-cred",
        8,
        reward,
        keyed "RewardCredIs(ctx.ScriptInfo, k)" );
      ("cert-kind", 6, cert, flat "CertKindIs(ctx.TxInfo, 2)");
      ("cert-cred", 8, cert, keyed "CertCredIs(ctx.TxInfo, k)");
      ("voter-kind", 6, vote, flat "VoterKindIs(ctx.TxInfo, 0)");
      ("voter-cred", 8, vote, keyed "VoterCredIs(ctx.TxInfo, k)");
      ("proposal-action", 6, prop, flat "ProposalActionIs(ctx.TxInfo, 2)");
      ( "proposal-deposit",
        6,
        prop,
        flat "ProposalDepositAtLeast(ctx.TxInfo, 1000)" );
      ("own-hash", 8, spend, keyed "OwnHashIs(ctx.TxInfo, k)");
      ( "threshold",
        10,
        spend,
        keyed3 "CountUniqueAtLeast(ctx.TxInfo, 8, 2, a, b, c)" );
    ];
  (* A wrong-purpose cast refuses naming the needed cast. *)
  assert_needs_cast ~label:"wrong-cast" ~line:10 ~cast:mint
    {|program WrongCast63;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|};
  (* Legs under connectives refuse the same way. *)
  assert_needs_cast ~label:"under-or" ~line:6 ~cast:mint
    (flat
       "MintsExactlyOne(ctx.TxInfo) or MintsExactlyOne(ctx.TxInfo)");
  assert_needs_cast ~label:"under-not" ~line:6 ~cast:mint
    (flat "not MintsExactlyOne(ctx.TxInfo)");
  (* Controls: the matching cast compiles. *)
  (match
     (compile
        {|program CastMint63;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  MintScript: PlutusV3.MintingScript;
begin
  MintScript :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|})
       .Cabol_backend.Compile.artifacts
   with
  | Some _ -> ()
  | None -> assert_failure "cast mint control: must compile");
  (match
     (compile
        (Printf.sprintf
           {|program CastSpend63;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  a: PaymentKeyHash = PaymentKeyHash('%s');
  b: PaymentKeyHash = PaymentKeyHash('%s');
  c: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(CountUniqueAtLeast(ctx.TxInfo, 8, 2, a, b, c));
  accept
end.|}
           key key2 key3))
       .Cabol_backend.Compile.artifacts
   with
  | Some _ -> ()
  | None -> assert_failure "cast threshold control: must compile")

let suite =
  "pascard-purpose-leg-truth"
  >::: [
         "minting purpose rejects Spending / accepts Minting"
         >:: test_minting_purpose_not_spending_guard;
         "two validity legs conjunction" >:: test_two_validity_conjunction;
         "public compile_legs two Validity no find_map"
         >:: test_public_compile_legs_two_validity_no_find_map;
         "two paid legs conjunction" >:: test_two_paid_conjunction;
         "two message legs conjunction" >:: test_two_message_conjunction;
         "two sha256 legs conjunction (twin)" >:: test_two_sha256_conjunction;
         "two sha256 legs conjunction at -O1 (twin)"
         >:: test_two_sha256_conjunction_o1;
         "two authority legs conjunction" >:: test_two_authority_conjunction;
         "ADDENDUM 6(3) purpose-cast refusal" >:: test_purpose_cast_refusal;
         "mixed signer/validity/paid preserve all"
         >:: test_mixed_legs_preserve_all;
         "fixed Signer + Validity_datum deadline composition"
         >:: test_fixed_signer_plus_validity_datum;
         "fixed Signer/deadline source order survives lowering"
         >:: test_fixed_signer_deadline_source_order_emitted;
         "fixed Signer + datum unlock_time validity admits"
         >:: test_fixed_signer_unlock_time_validity_admits;
         "fixed Signer + duplicate Validity_datum has no locked spelling (FLAG)"
         >:: test_fixed_signer_duplicate_validity_no_locked_spelling_flagged;
         "fixed Signer+deadline then Paid has no locked spelling (FLAG)"
         >:: test_fixed_signer_deadline_paid_no_locked_spelling_flagged;
         "fixed Signer then Signer_datum has no locked spelling (FLAG)"
         >:: test_fixed_signer_then_signer_datum_no_locked_spelling_flagged;
         "Redeemer.Sha256 odd hex refused at REQUIRE"
         >:: test_bad_redeemer_sha256_refused_at_require;
         "datum shortcut keeps both legs"
         >:: test_datum_shortcut_keeps_both_legs;
         "unknown Datum signer field has no locked spelling (FLAG)"
         >:: test_datum_unknown_signer_field_no_locked_spelling_flagged;
         "duplicate Datum.deadline validity has no locked spelling (FLAG)"
         >:: test_datum_duplicate_validity_no_locked_spelling_flagged;
         "datum unlock_time validity admits"
         >:: test_datum_unlock_time_validity_admits;
         "DEF-H-01 swapped-order record reads declared indices"
         >:: test_datum_swapped_record_reads_declared_indices;
         "DEF-H-01 extra field never substitutes for deadline"
         >:: test_datum_extra_field_reads_real_deadline;
         "DEF-H-01 check and compile agree on exact shortcut"
         >:: test_datum_shortcut_check_agrees_with_compile;
         "DEF-H-01 shortcut without unique record is refused"
         >:: test_datum_shortcut_without_unique_record_refused;
         "StartsAfter literal has no locked spelling (FLAG)"
         >:: test_starts_after_literal_no_locked_spelling_flagged;
         "accept-not-terminal is located E007 with file/CLI atomicity"
         >:: test_accept_not_followed_by_require;
         "nested case-arm has no locked spelling (FLAG)"
         >:: test_nested_case_arm_no_locked_spelling_flagged;
         "teaching --source-map uses real filename and validates"
         >:: test_teaching_source_map_filename_and_uplc;
         "PROGRAM mapping has no locked spelling (FLAG)"
         >:: test_teaching_program_mapping_no_locked_spelling_flagged;
         "source purpose authoritative; API fills omitted only"
         >:: test_source_purpose_authoritative_over_api;
         "atomic publish injected allocation/backup-2/publish-2"
         >:: test_atomic_publish_injected_failures;
         "CLI --source-map atomic publish / refuse without map"
         >:: test_cli_source_map_atomic_publish;
       ]

let () = run_test_tt_main suite
