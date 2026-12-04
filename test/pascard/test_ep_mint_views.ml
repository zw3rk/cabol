(* EP-PASCARD capability 4 — mint views (FAM-1 parity row 4).
   Locked [require(AuthoritySpent(ctx.TxInfo, '<64-hex>', 0));] and
   [require(MintsExactlyOne(ctx.TxInfo));] reuse the shared backend's
   mint walks through their leaf seam: the fragments project
   mint/inputs themselves from the context variable and read the
   running script's own policy from ScriptInfo, with the same
   exactly-one/dedup shape the older routes use (serialized-identical
   inputs count once; a second own-policy entry rejects; the
   Guard_minting purpose check fails closed). The authority TxId and
   index are compile-time. Lane 88 r21 (ADDENDUM 12 (8)): the slot is
   an allow-list by origin — a quoted 64-hex literal decodes to the
   32-byte TxId (upper/mixed case decode identically); any other
   quoted width, a 64-character non-hex string, and a 28-byte key
   const refuse located PASC-EP-E015 (wording modelled on Karda's
   KARD-E2823), through direct requires, routine substitution, [if]
   branches, [case] arms and [not]/[and]/[or]. Ledger reads, params,
   integers, unbound names and calls keep PASC-EP-E008 (the lowering
   bakes static bytes only); the authority index must fit the backend
   integer (the older route's finite-index
   rule). Like [case] (capability 1) and the value leg (capability 3)
   the mint legs honor the connective continuations (B1): wrong
   quantity/count/absence runs [fail] under [or]/[not]/[if], while the
   duplicate-policy entry stays a located reject (malformed Value).
   Tests (cells, all through the pinned pluc under direnv):
   + mint_accepts_battery — the locked FC04-stem shape accepts the
     one-shot mint and rejects two-tokens / quantity-two /
     absent-own-policy / authority-absent / authority-twice /
     authority-wrong-index, and ignores a foreign policy minting
     alongside (default, -O1).
   + mint_twin_agrees — the older-route twin (the verbatim FC04 port)
     is retired (located 1:1 PASC-SURFACE-RETIRED, no artifact, at
     default and -O1); the locked side keeps the whole battery against
     the expected table.
   + mint_malformed_and_purpose — a malformed mint Value and a
     spending ScriptInfo reject on the locked route (fail closed).
   + mint_spending_gate — mint legs under a locked SpendingScript cast
     are a located E008 refusal (ADDENDUM 6(3)); the older route is
     retired (PASC-SURFACE-RETIRED, no artifact, at default and -O1).
   + mint_or_terminal — an or-left mint leg runs the right branch on
     mismatch (B1): a mismatching mint with a satisfied right branch
     accepts.
   + mint_connectives / authority_connectives — [not]/[if] over the
     mint leg and [or]/[not]/[if] over the authority leg (B1; default,
     -O1).
   + mint_cross_purpose — purpose-bound legs without a cast are a
     located E008 refusal (B1; ADDENDUM 6(3) removed the runtime
     leg-false path, so the connective interplay never evaluates).
   − mint_refusals — located checker refusals (E008/E015 locked; the
     old route is retired), no artifact.
   + mint_txid_widths — every quoted width but 64 hex refuses located
     PASC-EP-E015 (default, -O1), no artifact; 64-hex upper/mixed
     compile.
   + mint_txid_origins — a 28-byte key const refuses E015 (naming the
     const); int const/literal, params, redeemer reads and unbound
     names keep E008.
   + mint_txid_routes — short literals through procedures, functions,
     [if] branches, [case] arms and [not]/[or] refuse E015; a const
     through helpers refuses E015.
   + mint_txid_helper_accepts — 64-hex through procedures, functions,
     [and] and a [case] arm compiles (default, -O1) and runs the
     battery: real 32-byte txid accepts, other txids reject (pinned
     pluc).
   R mint_exemplar — the older-route original is retired
     (PASC-SURFACE-RETIRED, no artifact, at default and -O1); the
     enrolled FC04 port rewrite (locked) keeps the battery against
     the expected table (default, -O1). *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture
module Pv3 = Cabol_common.Plutus_v3

let workspace_root =
  match Sys.getenv_opt "PASCARD_WORKSPACE_ROOT" with
  | Some r when r <> "" -> r
  | _ -> Sys.getcwd ()

let repo_path rel = Filename.concat workspace_root rel

let cli_path =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p -> failwith ("PASCARD_PUBLIC_CLI set but missing: " ^ p)
  | None -> failwith "PASCARD_PUBLIC_CLI unset — run via @test/pascard/runtest"

let fc04_port_path =
  repo_path
    "examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard"

let contains hay needle =
  let n = String.length needle and m = String.length hay in
  let rec go i =
    if i + n > m then false
    else if String.sub hay i n = needle then true
    else go (i + 1)
  in
  if n = 0 then true else go 0

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc) (fun () ->
      output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

(* Compile [src] with the public CLI at [opt] ("" = default). Returns the
   UPLC text on success, fails the test with the CLI diagnostics. *)
let compile_cli ~label ~opt src =
  let src_path = Filename.temp_file "ep_mint_src" ".pascard" in
  let uplc_path = Filename.temp_file "ep_mint_uplc" ".uplc" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      (* The temp file pre-exists empty: remove it first so a failed
         compile cannot masquerade as an empty artifact. *)
      (try Sys.remove uplc_path with Sys_error _ -> ());
      let cmd =
        Printf.sprintf "%s compile %s %s -o %s 2>&1" (Filename.quote cli_path)
          (if opt = "" then "" else "-O " ^ opt)
          (Filename.quote src_path) (Filename.quote uplc_path)
      in
      let ic = Unix.open_process_in cmd in
      let log =
        Fun.protect
          ~finally:(fun () -> try ignore (Unix.close_process_in ic) with _ -> ())
          (fun () ->
            let buf = Buffer.create 256 in
            (try
               while true do
                 Buffer.add_channel buf ic 4096
               done
             with End_of_file -> ());
            Buffer.contents buf)
      in
      if Sys.file_exists uplc_path then (
        let uplc = read_file uplc_path in
        (try Sys.remove uplc_path with Sys_error _ -> ());
        uplc)
      else assert_failure (label ^ " did not compile: " ^ log))

(* Retire [src] at the public CLI at [opt] ("" = default): nonzero exit,
   empty stdout, no artifact (including the .uplc.map), and the single
   located 1:1 [PASC-SURFACE-RETIRED] naming the locked form. *)
(* Lane 88 r22: the older-route twin retires — it refuses at default
   and -O1 with no artifact; the locked side keeps its battery. *)
let assert_cli_retired ~label ~opt src =
  let src_path = Filename.temp_file "ep_mint_ret" ".pascard" in
  let uplc_path = src_path ^ ".uplc" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove src_path with Sys_error _ -> ());
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove (uplc_path ^ ".map") with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_mint_ret" ".out" in
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s %s -o %s >%s 2>&1"
             (Filename.quote cli_path)
             (if opt = "" then "" else "-O " ^ opt)
             (Filename.quote src_path) (Filename.quote uplc_path)
             (Filename.quote out_path))
      in
      let log = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      assert_bool (label ^ ": retired must refuse") (status <> 0);
      assert_bool
        (label ^ ": retired code, got: " ^ log)
        (contains log "[PASC-SURFACE-RETIRED]");
      assert_bool (label ^ ": retired located at 1:1, got: " ^ log)
        (contains log ":1:1:");
      assert_bool (label ^ ": retired names the locked form, got: " ^ log)
        (contains log "locked surface");
      assert_bool (label ^ ": no artifact") (not (Sys.file_exists uplc_path));
      assert_bool
        (label ^ ": no artifact map")
        (not (Sys.file_exists (uplc_path ^ ".map"))))

(* Refuse [src] at the public CLI; the stderr must carry [code]. *)
let assert_cli_refuses ~label ~code src =
  let src_path = Filename.temp_file "ep_mint_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_mint_neg" ".out" in
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s >%s 2>&1" (Filename.quote cli_path)
             (Filename.quote src_path) (Filename.quote out_path))
      in
      let log = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      assert_bool (label ^ ": must refuse") (status <> 0);
      assert_bool (label ^ ": must carry " ^ code ^ ", got: " ^ log)
        (contains log ("[" ^ code ^ "]")))

let run_pluc uplc_path arg =
  assert_bool "pluc is required for mint cells"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ep-mint-pluc" ".stdout" in
  let err_path = Filename.temp_file "ep-mint-pluc" ".stderr" in
  let out_fd = Unix.openfile out_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      close_noerr out_fd;
      close_noerr err_fd;
      (try Sys.remove out_path with Sys_error _ -> ());
      (try Sys.remove err_path with Sys_error _ -> ()))
    (fun () ->
      let argv =
        [| "pluc"; "--costs-stdout"; "--timeout"; "25"; uplc_path; "--arg"; arg |]
      in
      let pid = Unix.create_process "pluc" argv Unix.stdin out_fd err_fd in
      close_noerr out_fd;
      close_noerr err_fd;
      let _, status = Unix.waitpid [] pid in
      let code =
        match status with
        | Unix.WEXITED c -> c
        | Unix.WSIGNALED s | Unix.WSTOPPED s -> 128 + s
      in
      (code, read_file out_path, read_file err_path))

type verdict = Accept | Reject

let classify label (code, stdout, stderr) =
  let blob = stdout ^ "\n" ^ stderr in
  if code = 0 then
    if contains stdout "(con unit ())" then Accept
    else
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 without the unit term: %s" label blob)
  else if contains blob "error term" || contains blob "Encountered error" then
    Reject
  else if contains blob "Type mismatch:" || contains blob "Evaluation error:" then
    (* Machine fault: a malformed ledger shape fails closed on both
       routes. *)
    Reject
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let evaluate label uplc arg =
  let uplc_path = Filename.temp_file "ep-mint-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let assert_verdict label expected actual =
  let show = function Accept -> "accept" | Reject -> "reject" in
  assert_equal ~msg:label ~printer:show expected actual

(* ------------------------------------------------------------------ *)
(* Subjects.                                                          *)
(* ------------------------------------------------------------------ *)

let txid_hex = String.make 64 '1'

(* Locked FC04-stem shape: MintingScript cast + AuthoritySpent (quoted
   64-hex TxId literal) + MintsExactlyOne. *)
let locked_mint_src =
  Printf.sprintf
    {|program FamilyOneShotMint;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(AuthoritySpent(ctx.TxInfo, '%s', 0));
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|} txid_hex

(* Older-route twin: the verbatim FC04 port. *)
let twin_mint_src =
  Printf.sprintf
    {|program FamilyOneShotMint;
params Context
purpose minting
begin
  require Context.Tx.AuthoritySpent("%s", 0);
  require Context.Tx.MintsExactlyOne();
  accept
end.
|} txid_hex

(* Older-route spending+mint shell: the older route refuses mint legs
   under a spending purpose (PASC-E2330). *)
let old_spending_mint_src =
  Printf.sprintf
    {|program SpendMint;
params Context
purpose spending
begin
  require Context.Tx.AuthoritySpent("%s", 0);
  require Context.Tx.MintsExactlyOne();
  accept
end.
|} txid_hex

(* Locked spending-gated mint shape: compiles (the checker leaves
   purpose interplay to the fragment guards) but rejects at runtime
   (fail closed). *)
let locked_spending_src =
  Printf.sprintf
    {|program SpendMintLocked;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(AuthoritySpent(ctx.TxInfo, '%s', 0));
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|} txid_hex

(* Locked or-left shape (B1): a mismatching mint leg runs the [fail]
   continuation, so a satisfied right branch accepts. *)
let locked_or_src ben_hex =
  Printf.sprintf
    {|program MintOr;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
const
  ben: PaymentKeyHash = PaymentKeyHash('%s');
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(MintsExactlyOne(ctx.TxInfo) or SignedBy(ctx.TxInfo, ben));
  accept
end.|} ben_hex

let neg_shell cond =
  Printf.sprintf
    {|program MintNeg;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
const
  ben: PaymentKeyHash = PaymentKeyHash('82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b');
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(%s);
  accept
end.|} cond

let neg_param_shell cond =
  Printf.sprintf
    {|program MintNegParam;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; ix: Integer;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(%s);
  accept
end.|} cond

(* ------------------------------------------------------------------ *)
(* Context battery.                                                   *)
(* ------------------------------------------------------------------ *)

let decode_hex_exact what hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> failwith (what ^ " is not hex")

let policy = decode_hex_exact "FC04 policy" "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"
let other_policy = decode_hex_exact "other policy" (String.make 56 'a')
let authority = decode_hex_exact "FC04 authority" (String.make 64 '1')
let other_txid = decode_hex_exact "other txid" (String.make 64 '2')
let ben28 = String.make 28 'b'

let minting_base ?(policy_hint = policy) () =
  Fx.Minting
    { Fx.currency_symbol = policy_hint; redeemer_int = 0; lovelace_have = 0;
      lovelace_need = 0 }

let mint_ctx ~entries ~input_refs =
  Fx.to_script_context_data
    ~mint:(Fx.data_mint_value entries) ~input_refs
    (minting_base ())

let good_entries = [ (policy, [ ("nft", 1) ]) ]
let good_refs = [ (other_txid, 0); (authority, 0) ]

let data_constr tag fields = U.Constr (Z.of_int tag, fields)

(* Render Data the way pluc parses an applied constant (old syntax:
   Constr/I/B/List/Map — see scripts/cost/contexts.py render_arg). *)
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
              (fun (k, v) -> Printf.sprintf "(%s, %s)" (render_data k) (render_data v))
              pairs))

let arg_of_data d = Printf.sprintf "(con data (%s))" (render_data d)

let rec replace_at index value = function
  | [] -> None
  | _ :: rest when index = 0 -> Some (value :: rest)
  | head :: rest -> (
      match replace_at (index - 1) value rest with
      | None -> None
      | Some rest -> Some (head :: rest))

let alter_txinfo_field field value = function
  | U.Constr (context_tag, [ U.Constr (txinfo_tag, fields); redeemer; purpose ]) -> (
      match replace_at field value fields with
      | Some fields ->
          U.Constr
            (context_tag, [ U.Constr (txinfo_tag, fields); redeemer; purpose ])
      | None -> assert_failure "TxInfo field index out of range")
  | _ -> assert_failure "fixture is not a ScriptContext Constr"

let spending_base_ctx ~mint ~input_refs =
  Fx.to_script_context_data ~mint:(Fx.data_mint_value mint)
    ~input_refs
    (Fx.Spending
       { Fx.tx_id = "mint-spend"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = ben28 })

(* (label, entries, input_refs, expected verdict). *)
let battery =
  [
    ("one-shot", good_entries, good_refs, Accept);
    ("two-tokens", [ (policy, [ ("nft", 1); ("x", 1) ]) ], good_refs, Reject);
    ("quantity-two", [ (policy, [ ("nft", 2) ]) ], good_refs, Reject);
    ( "absent-policy",
      [ (other_policy, [ ("nft", 1) ]) ],
      good_refs,
      Reject );
    ("authority-absent", good_entries, [ (other_txid, 0) ], Reject);
    ( "authority-twice",
      good_entries,
      [ (authority, 0); (authority, 0) ],
      Reject );
    ("authority-wrong-index", good_entries, [ (authority, 1) ], Reject);
    ( "foreign-policy",
      [ (policy, [ ("nft", 1) ]); (other_policy, [ ("nft", 5) ]) ],
      good_refs,
      Accept );
  ]

let run_battery ~label uplc =
  List.iter
    (fun (name, entries, refs, want) ->
      let arg = arg_of_data (mint_ctx ~entries ~input_refs:refs) in
      assert_verdict (label ^ "/" ^ name) want
        (evaluate (label ^ "/" ^ name) uplc arg))
    battery

(* ------------------------------------------------------------------ *)
(* Cells.                                                             *)
(* ------------------------------------------------------------------ *)

let test_mint_accepts_battery _ =
  let uplc_default = compile_cli ~label:"locked/default" ~opt:"" locked_mint_src in
  run_battery ~label:"locked/default" uplc_default;
  let uplc_o1 = compile_cli ~label:"locked/-O1" ~opt:"1" locked_mint_src in
  run_battery ~label:"locked/-O1" uplc_o1

let test_mint_twin_agrees _ =
  (* Lane 88 r22: the older-route FC04 port is retired at default and
     -O1 (located 1:1 PASC-SURFACE-RETIRED, no artifact); the locked
     side keeps the whole battery against the expected table. *)
  assert_cli_retired ~label:"older/default" ~opt:"" twin_mint_src;
  assert_cli_retired ~label:"older/-O1" ~opt:"1" twin_mint_src;
  let locked_default = compile_cli ~label:"locked/default" ~opt:"" locked_mint_src in
  let locked_o1 = compile_cli ~label:"locked/-O1" ~opt:"1" locked_mint_src in
  run_battery ~label:"locked/default" locked_default;
  run_battery ~label:"locked/-O1" locked_o1

let test_mint_malformed_and_purpose _ =
  (* A malformed mint Value and a spending ScriptInfo reject on the
     locked route: fail closed. The older-route twin agrees
     (pinned in test_mint_twin_agrees). *)
  let locked = compile_cli ~label:"locked/default" ~opt:"" locked_mint_src in
  let malformed =
    arg_of_data
      (alter_txinfo_field Pv3.TxInfo.mint (data_constr 9 [])
         (mint_ctx ~entries:good_entries ~input_refs:good_refs))
  in
  assert_verdict "malformed/locked" Reject
    (evaluate "malformed/locked" locked malformed);
  let spending =
    arg_of_data (spending_base_ctx ~mint:good_entries ~input_refs:good_refs)
  in
  assert_verdict "purpose/locked" Reject
    (evaluate "purpose/locked" locked spending)

let test_mint_spending_gate _ =
  (* ADDENDUM 6(3): purpose-bound legs without the matching cast are a
     located compile-time error naming the needed cast (opt-independent:
     fires before optimization). The locked SpendingScript shape
     (AuthoritySpent + MintsExactlyOne under a Spending cast) is
     PASC-EP-E008; the older route is retired (Lane 88 r22: located 1:1
     PASC-SURFACE-RETIRED, no artifact, at default and -O1). *)
  assert_cli_refuses ~label:"spending+mint locked" ~code:"PASC-EP-E008"
    locked_spending_src;
  assert_cli_retired ~label:"spending+mint older" ~opt:"" old_spending_mint_src;
  assert_cli_retired ~label:"spending+mint older -O1" ~opt:"1"
    old_spending_mint_src

let test_mint_or_terminal _ =
  (* An or-left mint leg runs the right branch on mismatch (B1): a
     mismatching mint with a satisfied right branch accepts. *)
  let ben_hex =
    let buf = Buffer.create 56 in
    Bytes.iter
      (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
      (Bytes.of_string ben28);
    Buffer.contents buf
  in
  let uplc = compile_cli ~label:"or/default" ~opt:"" (locked_or_src ben_hex) in
  let bad_mint =
    arg_of_data
      (Fx.to_script_context_data
         ~mint:(Fx.data_mint_value [ (policy, [ ("nft", 2) ]) ])
         ~input_refs:good_refs ~signatories:[ ben28 ] (minting_base ()))
  in
  assert_verdict "or/mint-false/signed" Accept
    (evaluate "or/mint-false/signed" uplc bad_mint);
  let good_mint =
    arg_of_data
      (Fx.to_script_context_data
         ~mint:(Fx.data_mint_value good_entries)
         ~input_refs:good_refs ~signatories:[] (minting_base ()))
  in
  assert_verdict "or/mint-true/unsigned" Accept
    (evaluate "or/mint-true/unsigned" uplc good_mint);
  let uplc_o1 = compile_cli ~label:"or/-O1" ~opt:"1" (locked_or_src ben_hex) in
  assert_verdict "or/-O1/mint-false/signed" Accept
    (evaluate "or/-O1/mint-false/signed" uplc_o1 bad_mint)

(* Lane 88 r13 (ADDENDUM 8(1) correction): a value leg under a
   non-Spending cast compiles — the cast pins the purpose exactly
   like the older route (r11 pairs: seven Minting-cast + SignedBy
   corpus rewrites verdict-agree). Coherence for MintsAssetAtLeast
   under Minting: minted asset present accepts; absent/short rejects;
   a Spending ScriptInfo rejects via the cast gate. *)
let locked_mint_value_src =
  Printf.sprintf
    {|program MintValue;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
const
  pol: PaymentKeyHash = PaymentKeyHash('%s');
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(MintsAssetAtLeast(ctx.TxInfo, pol, "6e6674", 1));
  accept
end.|}
    "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"

let test_mint_value_under_minting _ =
  let uplc = compile_cli ~label:"mint-value/default" ~opt:"" locked_mint_value_src in
  let uplc_o1 =
    compile_cli ~label:"mint-value/-O1" ~opt:"1" locked_mint_value_src
  in
  let present =
    arg_of_data
      (mint_ctx ~entries:[ (policy, [ ("nft", 1) ]) ] ~input_refs:good_refs)
  in
  let absent =
    arg_of_data (mint_ctx ~entries:[] ~input_refs:good_refs)
  in
  let short =
    arg_of_data
      (mint_ctx ~entries:[ (policy, [ ("nft", 0) ]) ] ~input_refs:good_refs)
  in
  let spending =
    arg_of_data (spending_base_ctx ~mint:good_entries ~input_refs:good_refs)
  in
  List.iter
    (fun (uplc, lv) ->
      assert_verdict (lv ^ "/present") Accept (evaluate (lv ^ "/present") uplc present);
      assert_verdict (lv ^ "/absent") Reject (evaluate (lv ^ "/absent") uplc absent);
      assert_verdict (lv ^ "/short") Reject (evaluate (lv ^ "/short") uplc short);
      assert_verdict (lv ^ "/spending") Reject
        (evaluate (lv ^ "/spending") uplc spending))
    [ (uplc, "default"); (uplc_o1, "-O1") ]

(* + connective matrices (B1): [not]/[if] over the mint leg and
   [or]/[not]/[if] over the authority leg run [fail] on a false
   verdict — default and -O1, pinned pluc. *)
let mint_not_src =
  {|program MintNot;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(not MintsExactlyOne(ctx.TxInfo));
  accept
end.|}

let mint_if_src =
  Printf.sprintf
    {|program MintIf;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  if MintsExactlyOne(ctx.TxInfo) then
    require(AuthoritySpent(ctx.TxInfo, '%s', 0));
  else accept;
  accept
end.|} txid_hex

let auth_or_src =
  Printf.sprintf
    {|program AuthOr;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(AuthoritySpent(ctx.TxInfo, '%s', 0) or MintsExactlyOne(ctx.TxInfo));
  accept
end.|} txid_hex

let auth_not_src =
  Printf.sprintf
    {|program AuthNot;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(not AuthoritySpent(ctx.TxInfo, '%s', 0));
  accept
end.|} txid_hex

let auth_if_src =
  Printf.sprintf
    {|program AuthIf;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  if AuthoritySpent(ctx.TxInfo, '%s', 0) then
    require(MintsExactlyOne(ctx.TxInfo));
  else accept;
  accept
end.|} txid_hex

let test_mint_connectives _ =
  let run label uplc' entries refs want =
    let arg = arg_of_data (mint_ctx ~entries ~input_refs:refs) in
    assert_verdict label want (evaluate label uplc' arg)
  in
  let check opt =
    let tag = if opt = "" then "" else "-O1" in
    let n = compile_cli ~label:("mint-not" ^ tag) ~opt mint_not_src in
    let i = compile_cli ~label:("mint-if" ^ tag) ~opt mint_if_src in
    (* [not] over the mint leg: absent accepts, present rejects. *)
    run ("mint-not" ^ tag ^ "/absent-accepts") n
      [ (other_policy, [ ("nft", 1) ]) ]
      good_refs Accept;
    run ("mint-not" ^ tag ^ "/present-rejects") n good_entries good_refs
      Reject;
    (* [if] over the mint leg: present checks authority, absent accepts. *)
    run ("mint-if" ^ tag ^ "/present+authority-accepts") i good_entries
      good_refs Accept;
    run ("mint-if" ^ tag ^ "/absent-accepts") i
      [ (other_policy, [ ("nft", 1) ]) ]
      good_refs Accept;
    run ("mint-if" ^ tag ^ "/present+noauthority-rejects") i good_entries
      [ (other_txid, 0) ] Reject
  in
  check "";
  check "1"

(* + cross-purpose guard routing (B1): purpose-bound legs without a
   cast are a located E008 refusal naming the needed cast (ADDENDUM
   6(3) removed the old runtime leg-false-under-wrong-purpose path, so
   [not MintsExactlyOne]/[if]-over-guard interplay never evaluates;
   correct-cast connectives live under B1). *)
let cross_not_src =
  {|program MintCrossNot;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(not MintsExactlyOne(ctx.TxInfo));
  require(not AuthoritySpent(ctx.TxInfo, '1111111111111111111111111111111111111111111111111111111111111111', 0));
  accept
end.|}

let cross_if_src = function
  | `Mint ->
      Printf.sprintf
        {|program MintCrossIf;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  if MintsExactlyOne(ctx.TxInfo) then
    require(AuthoritySpent(ctx.TxInfo, '%s', 0));
  else accept;
  accept
end.|} txid_hex
  | `Authority ->
      Printf.sprintf
        {|program AuthCrossIf;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  if AuthoritySpent(ctx.TxInfo, '%s', 0) then
    require(MintsExactlyOne(ctx.TxInfo));
  else accept;
  accept
end.|} txid_hex

let test_mint_cross_purpose _ =
  (* ADDENDUM 6(3): purpose-bound legs without a cast are a located
     compile-time error (PASC-EP-E008 naming the needed cast); the old
     runtime leg-false-under-wrong-purpose path is gone, so the
     connective interplay below never evaluates. The [not]/[if] over a
     guarded leg now only occurs with correct casts (B1 connectives).
     The check is opt-independent (fires before optimization). *)
  assert_cli_refuses ~label:"cross-not" ~code:"PASC-EP-E008" cross_not_src;
  assert_cli_refuses ~label:"cross-if-mint" ~code:"PASC-EP-E008"
    (cross_if_src `Mint);
  assert_cli_refuses ~label:"cross-if-auth" ~code:"PASC-EP-E008"
    (cross_if_src `Authority)

let test_authority_connectives _ =
  let run label uplc' entries refs want =
    let arg = arg_of_data (mint_ctx ~entries ~input_refs:refs) in
    assert_verdict label want (evaluate label uplc' arg)
  in
  let check opt =
    let tag = if opt = "" then "" else "-O1" in
    let o = compile_cli ~label:("auth-or" ^ tag) ~opt auth_or_src in
    let n = compile_cli ~label:("auth-not" ^ tag) ~opt auth_not_src in
    let i = compile_cli ~label:("auth-if" ^ tag) ~opt auth_if_src in
    (* [or]: either true disjunct accepts. *)
    run ("auth-or" ^ tag ^ "/both-true-accepts") o good_entries good_refs
      Accept;
    run ("auth-or" ^ tag ^ "/left-false-accepts") o good_entries
      [ (other_txid, 0) ] Accept;
    run ("auth-or" ^ tag ^ "/both-false-rejects") o
      [ (other_policy, [ ("nft", 1) ]) ]
      [ (other_txid, 0) ] Reject;
    (* [not]: absent accepts, present rejects. *)
    run ("auth-not" ^ tag ^ "/absent-accepts") n good_entries
      [ (other_txid, 0) ] Accept;
    run ("auth-not" ^ tag ^ "/present-rejects") n good_entries good_refs
      Reject;
    (* [if]: present checks the mint, absent accepts. *)
    run ("auth-if" ^ tag ^ "/present+mint-accepts") i good_entries good_refs
      Accept;
    run ("auth-if" ^ tag ^ "/absent-accepts") i good_entries
      [ (other_txid, 0) ] Accept;
    run ("auth-if" ^ tag ^ "/present+nomint-rejects") i
      [ (other_policy, [ ("nft", 1) ]) ]
      good_refs Reject
  in
  check "";
  check "1"

let test_mint_txid_kinds _ =
  (* Lane 88 r21 (ADDENDUM 12 (8)): known-bad txid bytes refuse located
     PASC-EP-E015 (was PASC-EP-E008 for the 64-nonhex shape; the const
     shape is new). *)
  assert_cli_refuses ~label:"64-char non-hex txid" ~code:"PASC-EP-E015"
    (neg_shell
       (Printf.sprintf "AuthoritySpent(ctx.TxInfo, '%s', 0)" (String.make 64 'z')));
  assert_cli_refuses ~label:"const txid" ~code:"PASC-EP-E015"
    (neg_shell "AuthoritySpent(ctx.TxInfo, ben, 0)");
  assert_cli_refuses ~label:"param index" ~code:"PASC-EP-E008"
    (neg_param_shell
       (Printf.sprintf "AuthoritySpent(ctx.TxInfo, '%s', ix)" txid_hex));
  assert_cli_refuses ~label:"bytes index" ~code:"PASC-EP-E008"
    (neg_shell
       (Printf.sprintf "AuthoritySpent(ctx.TxInfo, '%s', 'zero')" txid_hex));
  assert_cli_refuses ~label:"huge index" ~code:"PASC-EP-E008"
    (neg_shell
       (Printf.sprintf "AuthoritySpent(ctx.TxInfo, '%s', %s)" txid_hex
          (String.make 30 '9')))

(* Refuse [src] carrying both [code] and the message fragment [frag]. *)
let assert_cli_refuses_msg ~label ~code ~frag src =
  let src_path = Filename.temp_file "ep_mint_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_mint_neg" ".out" in
      let status =
        Sys.command
          (Printf.sprintf "%s compile %s >%s 2>&1" (Filename.quote cli_path)
             (Filename.quote src_path) (Filename.quote out_path))
      in
      let log = read_file out_path in
      (try Sys.remove out_path with Sys_error _ -> ());
      assert_bool (label ^ ": must refuse") (status <> 0);
      assert_bool (label ^ ": must carry " ^ code ^ ", got: " ^ log)
        (contains log ("[" ^ code ^ "]"));
      assert_bool (label ^ ": must name " ^ frag ^ ", got: " ^ log)
        (contains log frag))

(* Lane 88 r21 (ADDENDUM 12 (8)) width table: every quoted width but
   64 hex refuses PASC-EP-E015 at default and -O1, no artifact (the
   CLI helper fails the test if an artifact appears). Upper- and
   mixed-case 64-hex compile (case-insensitive decode, same bytes). *)
let ab_txid_hex =
  let s = Buffer.create 64 in
  for _ = 1 to 32 do Buffer.add_string s "aB" done;
  Buffer.contents s

let test_mint_txid_widths _ =
  let widths = [ 0; 1; 6; 31; 32; 62; 63; 65; 66; 128 ] in
  List.iter
    (fun n ->
      let lit = String.make n '1' in
      assert_cli_refuses
        ~label:(Printf.sprintf "width %d refuses" n)
        ~code:"PASC-EP-E015"
        (neg_shell
           (Printf.sprintf "AuthoritySpent(ctx.TxInfo, '%s', 0)" lit)))
    widths;
  assert_cli_refuses ~label:"0x-prefixed 66 refuses" ~code:"PASC-EP-E015"
    (neg_shell
       (Printf.sprintf "AuthoritySpent(ctx.TxInfo, '0x%s', 0)"
          (String.make 64 '1')));
  assert_cli_refuses_msg ~label:"64-char non-hex names the fault"
    ~code:"PASC-EP-E015" ~frag:"does not decode"
    (neg_shell
       (Printf.sprintf "AuthoritySpent(ctx.TxInfo, '%s', 0)"
          (String.make 64 'z')));
  (* Lane 88 r23 (N4): the width count is post-''-unescaping — 62 hex
     digits plus an escaped quote read as 63 characters. *)
  assert_cli_refuses_msg ~label:"escaped-quote width counts after unescaping"
    ~code:"PASC-EP-E015" ~frag:"got 63 characters after unescaping"
    (neg_shell
       (Printf.sprintf "AuthoritySpent(ctx.TxInfo, '%s''', 0)"
          (String.make 62 '1')));
  List.iter
    (fun (label, lit) ->
      let src =
        neg_shell (Printf.sprintf "AuthoritySpent(ctx.TxInfo, '%s', 0)" lit)
      in
      let uplc = compile_cli ~label:("txid-case/" ^ label) ~opt:"" src in
      let uplc_o1 = compile_cli ~label:("txid-case-o1/" ^ label) ~opt:"1" src in
      (* Both compile; the acceptance proof is the verdict test below. *)
      assert_bool (label ^ ": compiles") (String.length uplc > 0);
      assert_bool (label ^ ": -O1 compiles") (String.length uplc_o1 > 0))
    [ ("upper", String.make 64 'A'); ("mixed", ab_txid_hex) ]

let ab_txid = decode_hex_exact "ab txid" ab_txid_hex

(* Lane 88 r21: 64-hex upper/mixed spellings denote the same 32 bytes
   and evaluate identically (pinned pluc): the decoded txid accepts,
   any other txid rejects. *)
let test_mint_txid_case_insensitive _ =
  let src =
    neg_shell
      (Printf.sprintf "AuthoritySpent(ctx.TxInfo, '%s', 0)" ab_txid_hex)
  in
  List.iter
    (fun opt ->
      let tag = if opt = "" then "default" else "-O1" in
      let uplc = compile_cli ~label:("txid-mixed/" ^ tag) ~opt src in
      let accept_arg =
        arg_of_data (mint_ctx ~entries:good_entries ~input_refs:[ (ab_txid, 0) ])
      in
      assert_verdict ("mixed/" ^ tag ^ "/matching-txid-accepts") Accept
        (evaluate ("mixed/" ^ tag ^ "/matching-txid-accepts") uplc accept_arg);
      let reject_arg =
        arg_of_data
          (mint_ctx ~entries:good_entries ~input_refs:[ (other_txid, 0) ])
      in
      assert_verdict ("mixed/" ^ tag ^ "/other-txid-rejects") Reject
        (evaluate ("mixed/" ^ tag ^ "/other-txid-rejects") uplc reject_arg))
    [ ""; "1" ]

(* Lane 88 r21: origins. A 28-byte key const in the slot refuses E015
   naming the const; int consts/literals, script params, redeemer
   reads and unbound names keep the existing E008. *)
let test_mint_txid_origins _ =
  assert_cli_refuses_msg ~label:"28-byte key const names the const"
    ~code:"PASC-EP-E015" ~frag:"declared constant 'ben' holds 28 bytes"
    (neg_shell "AuthoritySpent(ctx.TxInfo, ben, 0)");
  assert_cli_refuses ~label:"int const keeps E008" ~code:"PASC-EP-E008"
    {|program MintNegIntConst;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
const
  n: PosixTime = 7;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(AuthoritySpent(ctx.TxInfo, n, 0));
  accept
end.|};
  assert_cli_refuses ~label:"int literal keeps E008" ~code:"PASC-EP-E008"
    (neg_shell "AuthoritySpent(ctx.TxInfo, 0, 0)");
  assert_cli_refuses ~label:"script param keeps E008" ~code:"PASC-EP-E008"
    {|program MintNegParam;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext; holder: PaymentKeyHash;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(AuthoritySpent(ctx.TxInfo, holder, 0));
  accept
end.|};
  assert_cli_refuses ~label:"redeemer read keeps E008" ~code:"PASC-EP-E008"
    (neg_shell "AuthoritySpent(ctx.TxInfo, ctx.Redeemer, 0)");
  assert_cli_refuses ~label:"unbound name keeps E008" ~code:"PASC-EP-E008"
    (neg_shell "AuthoritySpent(ctx.TxInfo, nosuch, 0)")

(* Lane 88 r21: routes. A short literal refuses E015 through a
   procedure argument, a function result, an [if] branch, a [case]
   arm and [not]/[or]; a const through a helper refuses E015 naming
   the const (substitution lands the origin at the slot — the Karda
   r22-B2/r23-B1 class is absent by construction). *)
let test_mint_txid_routes _ =
  let proc_shell call =
    Printf.sprintf
      {|program MintNegProc;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
procedure CheckTxid(t: PaymentKeyHash);
begin
  require(AuthoritySpent(ctx.TxInfo, t, 0));
end;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  %s
  accept
end.|} call
  in
  let func_shell cond =
    Printf.sprintf
      {|program MintNegFunc;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
function Id(x: PaymentKeyHash): PaymentKeyHash;
begin
  Id := x;
end;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(%s);
  accept
end.|} cond
  in
  assert_cli_refuses ~label:"proc short literal" ~code:"PASC-EP-E015"
    (proc_shell "CheckTxid('abc123');\n  require(MintsExactlyOne(ctx.TxInfo));");
  assert_cli_refuses_msg ~label:"proc const names the const"
    ~code:"PASC-EP-E015" ~frag:"declared constant 'ben' holds 28 bytes"
    (Printf.sprintf
       {|program MintNegProcConst;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
const
  ben: PaymentKeyHash = PaymentKeyHash('82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b');
procedure CheckTxid(t: PaymentKeyHash);
begin
  require(AuthoritySpent(ctx.TxInfo, t, 0));
end;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  CheckTxid(ben);
  accept
end.|});
  assert_cli_refuses ~label:"func short literal" ~code:"PASC-EP-E015"
    (func_shell "AuthoritySpent(ctx.TxInfo, Id('abc123'), 0)");
  assert_cli_refuses ~label:"if-branch short literal" ~code:"PASC-EP-E015"
    {|program MintNegIf;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  if MintsExactlyOne(ctx.TxInfo) then
    require(AuthoritySpent(ctx.TxInfo, 'abc123', 0));
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|};
  assert_cli_refuses ~label:"case-arm short literal" ~code:"PASC-EP-E015"
    {|program MintNegCase;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  case ctx.Redeemer of
    constr 0:
      require(AuthoritySpent(ctx.TxInfo, 'abc123', 0));
    constr 1:
      accept;
  end;
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|};
  assert_cli_refuses ~label:"not short literal" ~code:"PASC-EP-E015"
    (neg_shell
       (Printf.sprintf
          "not AuthoritySpent(ctx.TxInfo, '%s', 0)"
          (String.make 6 'a')));
  assert_cli_refuses ~label:"or short literal" ~code:"PASC-EP-E015"
    (neg_shell "AuthoritySpent(ctx.TxInfo, 'abc123', 0) or MintsExactlyOne(ctx.TxInfo)")

(* Lane 88 r21: 64-hex through helpers and dispatch compiles
   (default, -O1) and runs the battery — real 32-byte txid accepts,
   other txids reject (pinned pluc). *)
let test_mint_txid_helper_accepts _ =
  let proc_good =
    Printf.sprintf
      {|program MintProcGood;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
procedure CheckTxid(t: PaymentKeyHash);
begin
  require(AuthoritySpent(ctx.TxInfo, t, 0));
end;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  CheckTxid('%s');
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|} txid_hex
  in
  let func_good =
    Printf.sprintf
      {|program MintFuncGood;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
function Id(x: PaymentKeyHash): PaymentKeyHash;
begin
  Id := x;
end;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  require(AuthoritySpent(ctx.TxInfo, Id('%s'), 0));
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|} txid_hex
  in
  let and_good =
    neg_shell
      (Printf.sprintf
         "AuthoritySpent(ctx.TxInfo, '%s', 0) and MintsExactlyOne(ctx.TxInfo)"
         txid_hex)
  in
  List.iter
    (fun (label, src) ->
      let uplc = compile_cli ~label:(label ^ "/default") ~opt:"" src in
      run_battery ~label:(label ^ "/default") uplc;
      let uplc_o1 = compile_cli ~label:(label ^ "/-O1") ~opt:"1" src in
      run_battery ~label:(label ^ "/-O1") uplc_o1)
    [ ("proc-good", proc_good); ("func-good", func_good); ("and-good", and_good) ];
  (* Dispatch: the 64-hex arm accepts its txid under Constr 0, rejects
     a foreign txid, and the sibling arm accepts without the check. *)
  let case_good =
    Printf.sprintf
      {|program MintCaseGood;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Mint: PlutusV3.MintingScript;
begin
  Mint :=
    ctx.ScriptInfo as PlutusV3.MintingScript;
  case ctx.Redeemer of
    constr 0:
      require(AuthoritySpent(ctx.TxInfo, '%s', 0));
    constr 1:
      accept;
  end;
  require(MintsExactlyOne(ctx.TxInfo));
  accept
end.|} txid_hex
  in
  let with_redeemer r data =
    match data with
    | U.Constr (tag, [ txinfo; _; script_info ]) ->
        U.Constr (tag, [ txinfo; r; script_info ])
    | _ -> assert_failure "case-good: not a ScriptContext Constr"
  in
  List.iter
    (fun opt ->
      let tag = if opt = "" then "default" else "-O1" in
      let uplc = compile_cli ~label:("case-good/" ^ tag) ~opt case_good in
      let arm0_accept =
        arg_of_data
          (with_redeemer (data_constr 0 [])
             (mint_ctx ~entries:good_entries ~input_refs:good_refs))
      in
      assert_verdict ("case-good/" ^ tag ^ "/arm0-matching-accepts") Accept
        (evaluate ("case-good/" ^ tag ^ "/arm0-matching-accepts") uplc
           arm0_accept);
      let arm0_absent =
        arg_of_data
          (with_redeemer (data_constr 0 [])
             (mint_ctx ~entries:good_entries ~input_refs:[ (other_txid, 0) ]))
      in
      assert_verdict ("case-good/" ^ tag ^ "/arm0-absent-rejects") Reject
        (evaluate ("case-good/" ^ tag ^ "/arm0-absent-rejects") uplc arm0_absent);
      let arm1 =
        arg_of_data
          (with_redeemer (data_constr 1 [])
             (mint_ctx ~entries:good_entries
                ~input_refs:[ (other_txid, 0) ]))
      in
      assert_verdict ("case-good/" ^ tag ^ "/arm1-accepts") Accept
        (evaluate ("case-good/" ^ tag ^ "/arm1-accepts") uplc arm1))
    [ ""; "1" ]

let test_mint_arity _ =
  assert_cli_refuses ~label:"mints two operands" ~code:"PASC-EP-E008"
    (neg_shell "MintsExactlyOne(ctx.TxInfo, 0)");
  assert_cli_refuses ~label:"authority one operand" ~code:"PASC-EP-E008"
    (neg_shell "AuthoritySpent(ctx.TxInfo)");
  assert_cli_refuses ~label:"authority first operand" ~code:"PASC-EP-E008"
    (neg_shell
       (Printf.sprintf "AuthoritySpent(ben, '%s', 0)" txid_hex))

let test_mint_exemplar _ =
  (* Lane 88 r22: the verbatim original (older route) is retired at
     default and -O1 (located 1:1 PASC-SURFACE-RETIRED, no artifact).
     The enrolled FC04 port rewrite (locked) keeps the battery. *)
  assert_bool "enrolled FC04 port rewrite exists"
    (Sys.file_exists fc04_port_path);
  let src = read_file fc04_port_path in
  assert_bool "rewrite reads the locked mint views"
    (contains src "MintsExactlyOne(ctx.TxInfo)"
    && contains src ("AuthoritySpent(ctx.TxInfo, '" ^ txid_hex ^ "', 0)"));
  let uplc = compile_cli ~label:"fc04/default" ~opt:"" src in
  let uplc_o1 = compile_cli ~label:"fc04/-O1" ~opt:"1" src in
  assert_cli_retired ~label:"verbatim-original/default" ~opt:"" twin_mint_src;
  assert_cli_retired ~label:"verbatim-original/-O1" ~opt:"1" twin_mint_src;
  List.iter
    (fun (name, entries, refs, want) ->
      let arg = arg_of_data (mint_ctx ~entries ~input_refs:refs) in
      assert_verdict ("exemplar/default/" ^ name) want
        (evaluate ("exemplar/default/" ^ name) uplc arg);
      assert_verdict ("exemplar/-O1/" ^ name) want
        (evaluate ("exemplar/-O1/" ^ name) uplc_o1 arg))
    battery

let () =
  run_test_tt_main
    ("test-ep-mint-views"
    >::: [
           "mint: battery accepts/rejects (default, -O1)"
           >:: test_mint_accepts_battery;
           "mint: older-route twin retired, locked battery holds"
           >:: test_mint_twin_agrees;
           "mint: malformed and purpose reject on the locked route"
           >:: test_mint_malformed_and_purpose;
           "mint: spending gate fail-closed (locked E008, older retired)"
           >:: test_mint_spending_gate;
           "mint: or-left runs the right branch on mismatch"
           >:: test_mint_or_terminal;
           "mint: value leg under a Minting cast coheres"
           >:: test_mint_value_under_minting;
           "mint: not/if over the mint leg (B1)"
           >:: test_mint_connectives;
           "mint: cross-purpose guard routing (B1)"
           >:: test_mint_cross_purpose;
           "mint: or/not/if over the authority leg (B1)"
           >:: test_authority_connectives;
           "mint: txid/index kinds refused" >:: test_mint_txid_kinds;
           "mint: txid width table (E015)" >:: test_mint_txid_widths;
           "mint: mixed-case txid denotes the same bytes"
           >:: test_mint_txid_case_insensitive;
           "mint: txid origins (E015 const, E008 rest)"
           >:: test_mint_txid_origins;
           "mint: txid routes (helpers, branches, dispatch)"
           >:: test_mint_txid_routes;
           "mint: 64-hex through helpers/dispatch accepts"
           >:: test_mint_txid_helper_accepts;
           "mint: arity refused" >:: test_mint_arity;
           "mint: FC04 port rewrite holds, original retired"
           >:: test_mint_exemplar;
         ])
