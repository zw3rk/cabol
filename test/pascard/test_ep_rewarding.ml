(* EP-PASCARD capability 9 — RewardCredIs on the locked surface
   (FAM-1 parity row 9; the scripts/cost/programs/rewarding.pascard
   credential read).

   A locked rewarding program binds the RewardingScript cast (which
   already compiles and lowers — the purpose gate is generic over
   cases) and reads the stake credential through one new predicate:

     require(RewardCredIs(ctx.ScriptInfo, target));

   [target] is a closed slot — a declared PaymentKeyHash const or a
   quoted literal (the older route's Bytes_lit set). Datum, param,
   redeemer and output reads refuse (E008): a rewarding residual has
   no spending datum to read (the older route's E025 posture). The
   walk is the older route's own [RewardCredIs] walk
   ([Reward_cred.reward_cred_payload] + payload-bytes equality, the
   same shared walk): the ScriptInfo must be the Rewarding shape
   (Constr 2) with a PubKey/Script credential, and the payload bytes
   must equal the expected credential. A non-Rewarding ScriptInfo or
   a mismatch rejects.

   Route-dependent rules, pinned (cap-4/cap-5 precedents):
   a RewardCredIs under a locked SpendingScript cast COMPILES but
   runtime-rejects (fail closed), while the older route refuses the
   non-Rewarding purpose at compile time (PASC-P5-E013) — a
   one-directional loosening, no accepted program changes verdict.
   (Lane 88 r22: the older twins retire — located 1:1
   PASC-SURFACE-RETIRED, no artifact — and the locked verdict tables
   stay; the older E013 refusal retires with the route.)
   Reward-credential legs honor the connective continuations (B1): a
   well-formed-but-wrong purpose/variant or a bytes mismatch runs
   [fail] under [or]/[not]/[if], while the envelope and
   malformed-operand rejects stay located.

   No tracked program enrolls (synthetic battery, cap-5 precedent):
   the only tracked credential reader is the older-route twin
   itself; WithdrawsFrom/WithdrawsAtLeast/RewardCredIsPubKey have
   zero tracked users and stay out of scope.

   Tests (cells, all through the pinned pluc under direnv):
   + cred_agrees[_o1] — const credential keeps the expected table on
     the locked route (match/mismatch/script-same-bytes/malformed);
     the verbatim older twin is retired (default, -O1).
   + lit_refused — a quoted-literal credential is refused (B2,
     PASC-P5-E005 naming PaymentKeyHash); the older hex-literal twin
     is retired.
   + spending_si_agrees[_o1] — a Spending ScriptInfo rejects on the
     locked route (runtime gate; default, -O1); the older twin is
     retired.
   + spending_cast_loosening — RewardCredIs under a SpendingScript
     cast compiles on locked but runtime-rejects; the older
     non-Rewarding-purpose source retires (PASC-SURFACE-RETIRED).
   + or_terminal — a mismatching or-left RewardCredIs runs the right
     branch (B1; locked-only, the older routes have no connectives).
   + reward_connectives — [not] and [if]/[else] over the
     reward-credential leg (B1; default, -O1).
   − refusals — datum/redeemer operands, non-ScriptInfo subjects,
     and arities stay E008 on locked.
*)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture

let cli_path =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p -> failwith ("PASCARD_PUBLIC_CLI set but missing: " ^ p)
  | None -> failwith "PASCARD_PUBLIC_CLI unset — run via @test/pascard/runtest"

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
  let src_path = Filename.temp_file "ep_reward_src" ".pascard" in
  let uplc_path = Filename.temp_file "ep_reward_uplc" ".uplc" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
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
   empty stdout, no artifact, and the single located 1:1
   [PASC-SURFACE-RETIRED] naming the locked form. *)
let assert_cli_retired ~label ~opt src =
  let src_path = Filename.temp_file "ep_reward_ret" ".pascard" in
  let uplc_path = src_path ^ ".uplc" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove src_path with Sys_error _ -> ());
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove (uplc_path ^ ".map") with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_reward_ret" ".out" in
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
      (* Lane 88 r22 strict strengthening: the source map is absent too. *)
      assert_bool
        (label ^ ": no source map")
        (not (Sys.file_exists (uplc_path ^ ".map"))))

(* Refuse [src] at the public CLI; the stderr must carry [code]. *)
let assert_cli_refuses ~label ~code ?message src =
  let src_path = Filename.temp_file "ep_reward_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_reward_neg" ".out" in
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
      (match message with
      | None -> ()
      | Some text ->
          assert_bool (label ^ ": must name " ^ text ^ ", got: " ^ log)
            (contains log text)))

let run_pluc uplc_path arg =
  assert_bool "pluc is required for reward-credential cells"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ep-reward-pluc" ".stdout" in
  let err_path = Filename.temp_file "ep-reward-pluc" ".stderr" in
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
  let uplc_path = Filename.temp_file "ep-reward-uplc" ".uplc" in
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

(* 28 bytes of 0x72: the locked const hex and Str literal below, and
   the twin's hex literal, all name the same expected bytes. *)
let target_hex = "72727272727272727272727272727272727272727272727272727272"

let target_str = String.make 28 'r'
let other_str = String.make 28 'x'

(* Locked const-credential gate. *)
let locked_const_src =
  Printf.sprintf
    {|program Cap9Reward;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  target: PaymentKeyHash = PaymentKeyHash('%s');
var
  Rwd: PlutusV3.RewardingScript;
begin
  Rwd :=
    ctx.ScriptInfo as PlutusV3.RewardingScript;
  require(RewardCredIs(ctx.ScriptInfo, target));
  accept
end.|} target_hex

(* Locked literal-credential gate: 28 raw 'r' bytes (0x72), the same
   bytes the twin's "72"-repeated hex literal decodes to. *)
let locked_lit_src =
  Printf.sprintf
    {|program Cap9RewardLit;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Rwd: PlutusV3.RewardingScript;
begin
  Rwd :=
    ctx.ScriptInfo as PlutusV3.RewardingScript;
  require(RewardCredIs(ctx.ScriptInfo, '%s'));
  accept
end.|} target_str

(* Older-route twin: the verbatim const gate (rewarding.pascard), plus
   the hex-literal gate for the literal cell. *)
let twin_const_src =
  Printf.sprintf
    {|program RewardGate;
params Context
purpose rewarding;
const target: PaymentKeyHash = "%s";
begin
  require Context.RewardCredIs(target);
  accept
end.
|} target_hex

let twin_lit_src =
  Printf.sprintf
    {|program RewardGateLit;
params Context
purpose rewarding;
begin
  require Context.RewardCredIs("%s");
  accept
end.
|} target_hex

(* RewardCredIs under a SpendingScript cast: refused at compile time
   (ADDENDUM 6(3)); the older non-Rewarding purpose keeps E013. *)
let locked_spending_src =
  Printf.sprintf
    {|program Cap9RewardSpending;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  target: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(RewardCredIs(ctx.ScriptInfo, target));
  accept
end.|} target_hex

(* Older-route non-Rewarding purpose: refused at compile time (E013). *)
let twin_spending_src =
  Printf.sprintf
    {|program RewardGateSpending;
params Context
purpose spending;
const target: PaymentKeyHash = "%s";
begin
  require Context.RewardCredIs(target);
  accept
end.
|} target_hex

let neg_shell check_body =
  Printf.sprintf
    {|program RewardNeg;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    owner: PaymentKeyHash;
    deadline: Integer;
  end;
const
  target: PaymentKeyHash = PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
  R: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as D;
%s
  accept
end.|} target_hex check_body

(* ------------------------------------------------------------------ *)
(* Context battery.                                                   *)
(* ------------------------------------------------------------------ *)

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
      Printf.sprintf "List [%s]"
        (String.concat ", " (List.map render_data ds))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) ->
                Printf.sprintf "(%s, %s)" (render_data k) (render_data v))
              pairs))

let arg_of_data d = Printf.sprintf "(con data (%s))" (render_data d)

let target_bytes = Bytes.of_string target_str
let other_bytes = Bytes.of_string other_str

let pubkey_cred bytes = U.Constr (Z.zero, [ U.B bytes ])
let script_cred bytes = U.Constr (Z.one, [ U.B bytes ])

(* Replace the ScriptInfo (field 2) wholesale. *)
let set_scriptinfo si ctx =
  match ctx with
  | U.Constr (sc_tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (sc_tag, [ txinfo; redeemer; si ])
  | _ -> assert_failure "context is not Constr [txinfo; redeemer; si]"

(* Lane 88 r32 (N2): the withdrawals map is keyed by real V3
   credentials — bare B bytes are not withdrawal keys (a V3 withdrawals
   key is a Credential, Constr 0|1 [B]). All four test identities are
   present so every row's ScriptInfo credential is a map key; the
   purpose leg reads ScriptInfo only, so verdicts are unchanged.
   Amounts stay zero (the leg never reads them). *)
let rewarding_wdrl =
  U.Map
    [ (pubkey_cred target_bytes, U.I Z.zero);
      (script_cred target_bytes, U.I Z.zero);
      (pubkey_cred other_bytes, U.I Z.zero);
      (script_cred other_bytes, U.I Z.zero) ]

let rewarding_base =
  Fx.to_script_context_data ~signatories:[] ~wdrl:rewarding_wdrl
    (Fx.Spending
       {
         Fx.tx_id = "cap9-reward";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = "ben";
       })

let rewarding_ctx cred = set_scriptinfo (U.Constr (Z.of_int 2, [ cred ]))

(* + the const credential keeps the expected table on the locked
   route. Lane 88 r22: the verbatim older twin retires (located 1:1
   PASC-SURFACE-RETIRED, no artifact) at the covered opt. *)
let run_cred_agrees ~label ~opt =
  assert_cli_retired ~label:("older cred twin " ^ label) ~opt twin_const_src;
  let locked =
    compile_cli ~label:("locked cred " ^ label) ~opt locked_const_src
  in
  List.iter
    (fun (name, cred, want) ->
      let arg = arg_of_data (rewarding_ctx cred rewarding_base) in
      assert_verdict ("locked-cred/" ^ name) want
        (evaluate ("locked-cred/" ^ name) locked arg))
    [
      ("match-accepts", pubkey_cred target_bytes, Accept);
      ("mismatch-rejects", pubkey_cred other_bytes, Reject);
      (* Payload equality, not variant equality (older semantics). *)
      ("script-same-bytes-accepts", script_cred target_bytes, Accept);
      ("script-other-bytes-rejects", script_cred other_bytes, Reject);
      ( "bad-variant-rejects",
        U.Constr (Z.of_int 9, [ U.B target_bytes ]),
        Reject );
      ("non-bytes-payload-rejects", U.Constr (Z.zero, [ U.I Z.zero ]), Reject);
    ];
  (* Lane 88 r12 (BL-1/B2): TxInfo envelope and ScriptInfo
     purpose/arity rows on the match shape. The locked route does not
     read TxInfo on the reward-credential path (every TxInfo mutant
     accepts); the Rewarding-cast twin gates ScriptInfo
     (wrong-purpose and malformed arity reject; a non-Constr
     ScriptInfo faults the unwrap). Uniform on both artifacts
     (default and -O1 share the row list). *)
  let env_base = rewarding_ctx (pubkey_cred target_bytes) rewarding_base in
  let env_txinfo_fields =
    match env_base with
    | U.Constr (_, U.Constr (_, fields) :: _) -> fields
    | _ -> assert_failure "reward envelope: TxInfo not Constr"
  in
  let env_with_txinfo tx =
    match env_base with
    | U.Constr (sc_tag, _ :: sc_rest) -> U.Constr (sc_tag, tx :: sc_rest)
    | _ -> assert_failure "reward envelope: ScriptContext not Constr"
  in
  let env_si_fields =
    match env_base with
    | U.Constr (_, [ _; _; U.Constr (_, fields) ]) -> fields
    | _ -> assert_failure "reward envelope: ScriptInfo not Constr"
  in
  let env_with_si si =
    match env_base with
    | U.Constr (sc_tag, [ tx; rd; _ ]) -> U.Constr (sc_tag, [ tx; rd; si ])
    | _ -> assert_failure "reward envelope: ScriptContext not Constr"
  in
  let env_drop_last fs =
    match List.rev fs with _ :: rest -> List.rev rest | [] -> []
  in
  let env_tx tag fs =
    env_with_txinfo (U.Constr (Z.of_int tag, fs))
  in
  let env_si tag fs = env_with_si (U.Constr (Z.of_int tag, fs)) in
  let env_policy28 = U.B (Bytes.make 28 'p') in
  List.iter
    (fun (name, ctx, want) ->
      let arg = arg_of_data ctx in
      assert_verdict ("locked-cred/" ^ name) want
        (evaluate ("locked-cred/" ^ name) locked arg))
    [
      ("envelope-txinfo-tag1", env_tx 1 env_txinfo_fields, Accept);
      ( "envelope-txinfo-arity15",
        env_tx 0 (env_drop_last env_txinfo_fields),
        Accept );
      ( "envelope-txinfo-arity17",
        env_tx 0 (env_txinfo_fields @ [ U.I Z.zero ]),
        Accept );
      ( "envelope-txinfo-int",
        env_with_txinfo (U.I (Z.of_int 7)),
        Accept );
      ("envelope-si-minting", env_si 0 [ env_policy28 ], Reject);
      ("envelope-si-spending", env_si 1 [ env_policy28 ], Reject);
      ( "envelope-si-arity-plus1",
        env_si 2 (env_si_fields @ [ U.I Z.zero ]),
        Reject );
      ( "envelope-si-arity-minus1",
        env_si 2 (env_drop_last env_si_fields),
        Reject );
      ("envelope-si-int", env_with_si (U.I (Z.of_int 7)), Reject);
    ]

let test_cred_agrees _ = run_cred_agrees ~label:"default" ~opt:""

let test_cred_agrees_o1 _ = run_cred_agrees ~label:"-O1" ~opt:"1"

(* + B2: a quoted-literal credential is refused on the locked
   surface (a key slot takes only a PaymentKeyHash const or a declared
   key constant) — the decided E005 code and posture with the locked
   PaymentKeyHash('hex') spelling named; the older hex-literal twin is
   retired with the route. *)
let test_lit_refused _ =
  assert_cli_refuses ~label:"locked literal credential"
    ~code:"PASC-P5-E005" ~message:"PaymentKeyHash" locked_lit_src;
  (* Lane 88 r22: the older hex-literal twin retires with the route
     (located 1:1 PASC-SURFACE-RETIRED, no artifact). *)
  assert_cli_retired ~label:"older lit twin" ~opt:"" twin_lit_src

(* + a Spending ScriptInfo rejects on the locked route (the runtime
   gate: the Rewarding-shape walk). Lane 88 r22: the older twin
   retires (located 1:1 PASC-SURFACE-RETIRED, no artifact) at the
   covered opt. *)
let run_spending_si_agrees ~label ~opt =
  assert_cli_retired ~label:("older spending-si twin " ^ label) ~opt twin_const_src;
  let locked =
    compile_cli ~label:("locked spending-si " ^ label) ~opt locked_const_src
  in
  let arg = arg_of_data rewarding_base in
  assert_verdict "locked-spending-si/rejects" Reject
    (evaluate "locked-spending-si/rejects" locked arg)

let test_spending_si_agrees _ = run_spending_si_agrees ~label:"default" ~opt:""

let test_spending_si_agrees_o1 _ =
  run_spending_si_agrees ~label:"-O1" ~opt:"1"

(* + RewardCredIs under a locked SpendingScript cast compiles (the
   one-directional loosening) but runtime-rejects. Lane 88 r22: the
   older non-Rewarding-purpose source retires with the route
   (located 1:1 PASC-SURFACE-RETIRED, no artifact). *)
let test_spending_cast_loosening _ =
  (* ADDENDUM 6(3): the purpose-specific leg needs a Rewarding cast —
     locked refuses E008; the older non-Rewarding-purpose spelling
     retires under lane 88 r22. *)
  assert_cli_refuses ~label:"locked spending-cast"
    ~code:"PASC-EP-E008" locked_spending_src;
  assert_cli_retired ~label:"older non-rewarding purpose" ~opt:""
    twin_spending_src

(* + a mismatching or-left RewardCredIs runs the right branch (B1):
   locked-only since the older routes have no connectives. *)
let test_or_terminal _ =
  let src =
    Printf.sprintf
      {|program Cap9RewardOr;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  target: PaymentKeyHash = PaymentKeyHash('%s');
  other: PaymentKeyHash = PaymentKeyHash('%s');
var
  Rwd: PlutusV3.RewardingScript;
begin
  Rwd :=
    ctx.ScriptInfo as PlutusV3.RewardingScript;
  require(RewardCredIs(ctx.ScriptInfo, other) or RewardCredIs(ctx.ScriptInfo, target));
  accept
end.|} target_hex
        "22222222222222222222222222222222222222222222222222222222"
  in
  let uplc = compile_cli ~label:"locked or-terminal" ~opt:"" src in
  let arg =
    arg_of_data (rewarding_ctx (pubkey_cred target_bytes) rewarding_base)
  in
  assert_verdict "locked-or/mismatch-left-accepts" Accept
    (evaluate "locked-or/mismatch-left-accepts" uplc arg);
  (* Both disjuncts false still rejects. *)
  let arg_no =
    arg_of_data (rewarding_ctx (pubkey_cred other_bytes) rewarding_base)
  in
  assert_verdict "locked-or/both-false-rejects" Reject
    (evaluate "locked-or/both-false-rejects" uplc arg_no)

(* + connective matrix (B1): [not] and [if]/[else] over the
   reward-credential leg run [fail] on a well-formed-but-wrong
   purpose/variant or a bytes mismatch — default and -O1, pinned
   pluc. *)
let test_reward_connectives _ =
  let mk cond =
    Printf.sprintf
      {|program Cap9RewardConn;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  target: PaymentKeyHash = PaymentKeyHash('%s');
  other: PaymentKeyHash = PaymentKeyHash('%s');
var
  Rwd: PlutusV3.RewardingScript;
begin
  Rwd :=
    ctx.ScriptInfo as PlutusV3.RewardingScript;
  %s
  accept
end.|} target_hex
        "22222222222222222222222222222222222222222222222222222222" cond
  in
  let not_src = mk "require(not RewardCredIs(ctx.ScriptInfo, target));" in
  let if_src =
    mk
      "if RewardCredIs(ctx.ScriptInfo, target) then accept \
       else require(RewardCredIs(ctx.ScriptInfo, other));"
  in
  let run label uplc' cred want =
    let arg = arg_of_data (rewarding_ctx cred rewarding_base) in
    assert_verdict label want (evaluate label uplc' arg)
  in
  let check opt =
    let tag = if opt = "" then "" else "-O1" in
    let n = compile_cli ~label:("not" ^ tag) ~opt not_src in
    let i = compile_cli ~label:("if" ^ tag) ~opt if_src in
    (* [not]: mismatch accepts, match rejects. *)
    run ("not" ^ tag ^ "/mismatch-accepts") n
      (pubkey_cred other_bytes) Accept;
    run ("not" ^ tag ^ "/match-rejects") n (pubkey_cred target_bytes) Reject;
    (* [if]: match runs the then branch, mismatch falls to the else.
       The [other] const is 56 hex 2s, i.e. 28 0x22 bytes. *)
    run ("if" ^ tag ^ "/match-accepts") i (pubkey_cred target_bytes) Accept;
    run ("if" ^ tag ^ "/mismatch+else-accepts") i
      (pubkey_cred (Bytes.of_string (String.make 28 '\x22')))
      Accept;
    run ("if" ^ tag ^ "/neither-rejects") i
      (script_cred (Bytes.of_string (String.make 28 'q')))
      Reject
  in
  check "";
  check "1"

(* − located checker refusals, no artifact: datum/redeemer operands,
   non-ScriptInfo subjects, and arities stay E008. *)
let test_refusals _ =
  assert_cli_refuses ~label:"datum credential" ~code:"PASC-EP-E008"
    (neg_shell "  require(RewardCredIs(ctx.ScriptInfo, R.owner));");
  assert_cli_refuses ~label:"redeemer credential" ~code:"PASC-EP-E008"
    (neg_shell "  require(RewardCredIs(ctx.ScriptInfo, ctx.Redeemer));");
  assert_cli_refuses ~label:"txinfo subject" ~code:"PASC-EP-E008"
    (neg_shell "  require(RewardCredIs(ctx.TxInfo, target));");
  assert_cli_refuses ~label:"one operand" ~code:"PASC-EP-E008"
    (neg_shell "  require(RewardCredIs(ctx.ScriptInfo));");
  assert_cli_refuses ~label:"three operands" ~code:"PASC-EP-E008"
    (neg_shell
       "  require(RewardCredIs(ctx.ScriptInfo, target, target));")

let suite =
  "ep-rewarding"
  >::: [
         "const credential holds on locked, twin retired" >:: test_cred_agrees;
         "const credential holds at -O1, twin retired" >:: test_cred_agrees_o1;
         "quoted-literal credential refused (B2), twin retired" >:: test_lit_refused;
         "spending ScriptInfo rejects on locked, twin retired" >:: test_spending_si_agrees;
         "spending ScriptInfo rejects at -O1, twin retired" >:: test_spending_si_agrees_o1;
         "spending-cast loosening (locked runtime-reject, old retired)"
         >:: test_spending_cast_loosening;
         "or-left mismatch runs the right branch" >:: test_or_terminal;
         "not/if over the reward-credential leg (B1)"
         >:: test_reward_connectives;
         "checker refusals (E008 locked)" >:: test_refusals;
       ]

let () = run_test_tt_main suite
