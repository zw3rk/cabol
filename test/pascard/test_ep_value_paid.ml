(* EP-PASCARD capability 3 — value views (FAM-1 parity row 3).

   Locked [require(ValuePaidToAtLeast(ctx.TxInfo, ben, 40));] reuses the
   shared backend's bounded value walk through its leaf seam: the
   fragment projects the outputs itself from the context variable and
   sums matching lovelace with the same threshold, duplicate-dedup and
   overflow shape the older routes use (first-match credential equality
   on PubKey outputs, script credentials skipped, malformed shapes
   reject). The locked beneficiary/minimum binds stay outside and the
   locked continuation becomes the leaf. Unlike [case] (capability 1)
   the leg honors the connective continuations (B1): a below-minimum
   verdict runs [fail] under [or]/[not]/[if], while malformed shapes,
   overflow and the negative-minimum guard stay located rejects.

   Tests (cells, all through the pinned pluc under direnv):
   + paid_accepts_exact — the locked claim-stem shape (SignedBy +
     StartsAtOrAfter + ValuePaidToAtLeast, const beneficiary, literal
     minimum) accepts exact/over/split payments and rejects underpaid,
     wrong-credential and empty-output rows (default, -O1).
   + paid_twin_agrees — the older-route twin (the verbatim FC05 claim
     stem) is retired (located 1:1 PASC-SURFACE-RETIRED, no artifact, at
     default and -O1); the locked side keeps the whole battery against
     the expected table.
   + paid_dedup_agrees — serialized-identical outputs count every
     output on the locked route (lane 97 per-output sums).
   + paid_malformed_and_purpose — malformed outputs and non-spending
     purposes reject on the locked route (fail closed).
   + paid_datum_operands — datum beneficiary/minimum legs (the vault
     Claim-arm shape) keep the expected table on the locked route; the
     older-route datum twin is retired (default, -O1).
   + paid_or_terminal — an or-left value leg runs the right branch on
     mismatch (B1): a mismatching value with a satisfied right branch
     accepts (default, -O1).
   + paid_connectives — [not] and [if]/[else] over the value leg run
     [fail] on a below-minimum verdict (B1; default, -O1).
   − paid_negative_minimum / paid_operand_kinds / paid_arity — located
     checker refusals (E008), no artifact.
   R paid_exemplar — the older-route original is retired
     (PASC-SURFACE-RETIRED, no artifact); the enrolled FC05 claim stem
     rewrite (locked) keeps the battery against the expected table
     (default, -O1). *)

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

let fc05_claim_path =
  repo_path
    "examples/family/contracts/FC05-vault-claim-cancel/pascard/claim.pascard"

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
  let src_path = Filename.temp_file "ep_paid_src" ".pascard" in
  let uplc_path = Filename.temp_file "ep_paid_uplc" ".uplc" in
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

(* Refuse [src] at the public CLI; the stderr must carry [code]. *)
let assert_cli_refuses ~label ~code src =
  let src_path = Filename.temp_file "ep_paid_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_paid_neg" ".out" in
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

(* FAM-1 retirement (lane 88 r9): [src] is an older-route program. It
   must fail at the public CLI with located 1:1 [PASC-SURFACE-RETIRED]
   naming the locked form, and produce no artifact. *)
(* Lane 88 r22: [assert_cli_retired] pins the retirement — the
   claim/datum/exemplar twins refuse at default and -O1 with no
   artifact (including the .uplc.map); the locked ports keep their
   batteries. *)
let assert_cli_retired ~label ~opt src =
  let src_path = Filename.temp_file "ep_paid_ret" ".pascard" in
  let uplc_path = src_path ^ ".uplc" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove src_path with Sys_error _ -> ());
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove (uplc_path ^ ".map") with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_paid_ret" ".out" in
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

let run_pluc uplc_path arg =
  assert_bool "pluc is required for paid cells"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ep-paid-pluc" ".stdout" in
  let err_path = Filename.temp_file "ep-paid-pluc" ".stderr" in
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
  let uplc_path = Filename.temp_file "ep-paid-uplc" ".uplc" in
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

(* Locked claim-stem shape: SignedBy + StartsAtOrAfter + ValuePaidToAtLeast
   over a const beneficiary and a literal minimum (Spending cast, r13
   ADDENDUM 8(1)). *)
(* Lane 88 r13 (ADDENDUM 8(1), audit): the locked claim carries the
   Spending cast the older Spending-default route agrees with. *)
let locked_claim_src ben_hex =
  Printf.sprintf
    {|program ClaimPaid;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

const
  ben: PaymentKeyHash = PaymentKeyHash('%s');

var
  Spend: PlutusV3.SpendingScript;

begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  require(SignedBy(ctx.TxInfo, ben));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, 1000));
  require(ValuePaidToAtLeast(ctx.TxInfo, ben, 40));
  accept
end.|} ben_hex

(* Older-route twin: the verbatim FC05 claim stem. *)
let twin_claim_src ben_hex =
  Printf.sprintf
    {|program VaultS3ResidualSc;
params Context
const ben: PaymentKeyHash = "%s";
begin
  require Context.Tx.SignedBy(ben);
  require Context.Validity.StartsAtOrAfter(1000);
  require Context.Tx.ValuePaidToAtLeast(ben, 40);
  accept
end.
|} ben_hex

(* Locked datum-operand shape: the full vault Claim arm (capability-1 case
   dispatch over the redeemer plus SignedBy + StartsAtOrAfter +
   ValuePaidToAtLeast over an in-file datum record). The int fields are
   PosixTime-typed — the only integer datum field kind the locked
   surface reads (a dedicated Integer datum field is capability 7). *)
let locked_datum_src =
  {|program VaultClaimArm;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VaultDatum = record
    beneficiary: PaymentKeyHash;
    custodian: PaymentKeyHash;
    deadline: PosixTime;
    minimum: PosixTime;
  end;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VaultDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  ClaimDatum :=
    SpendScript.Datum as VaultDatum;

  case ctx.Redeemer of
    constr 0:
      require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
      require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
      require(ValuePaidToAtLeast(ctx.TxInfo, ClaimDatum.beneficiary, ClaimDatum.minimum));
      accept;
  end;
end.|}

(* Older-route datum twin: the verbatim FC05 vault (dispatch + Claim arm). *)
let twin_datum_src =
  {|(** Family FC05 vault: one artifact, Constr Claim/Cancel redeemer dispatch,
    operands read from the Spending Just-datum
    [Constr 0 [beneficiary, custodian, deadline, minimum]]. *)

program VaultClaimCancelV2;
params Context
type VaultDatum record
  beneficiary: PaymentKeyHash;
  custodian: PaymentKeyHash;
  deadline: Integer;
  minimum: Integer;
end;
type RecoveryAction = (Claim, Cancel);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(Datum.beneficiary);
    require Context.Validity.StartsAtOrAfter(Datum.deadline);
    require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(Datum.custodian);
    accept
  end
  end
end.
|}

(* Locked or-left shape (B1): a mismatching value leg runs the [fail]
   continuation, so a satisfied right branch accepts. *)
(* Lane 88 r13 (ADDENDUM 8(1), audit): the or-shape carries the
   Spending cast for its SignedBy arm. *)
let locked_or_src ben_hex =
  Printf.sprintf
    {|program ClaimPaidOr;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

const
  ben: PaymentKeyHash = PaymentKeyHash('%s');

var
  Spend: PlutusV3.SpendingScript;

begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  require(ValuePaidToAtLeast(ctx.TxInfo, ben, 40) or SignedBy(ctx.TxInfo, ben));
  accept
end.|} ben_hex

let neg_shell cond =
  Printf.sprintf
    {|program PaidNeg;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

const
  ben: PaymentKeyHash = PaymentKeyHash('82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b');

begin
  require(%s);
  accept
end.|} cond

(* ------------------------------------------------------------------ *)
(* Context battery.                                                   *)
(* ------------------------------------------------------------------ *)

let ben28 = String.make 28 'b'
let other28 = String.make 28 'o'

let encode_hex bytes =
  let buf = Buffer.create (2 * Bytes.length bytes) in
  Bytes.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buf

let data_i n = U.I (Z.of_int n)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let base_ctx () =
  Fx.to_script_context_data
    ~output_addrs:[ (ben28, 40) ]
    ~signatories:[ ben28 ] ~validity_lower:1000
    (Fx.Spending
       {
         Fx.tx_id = "ep-value-paid";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = ben28;
       })

let rec replace_at index value = function
  | [] -> None
  | _ :: rest when index = 0 -> Some (value :: rest)
  | head :: rest -> (
      match replace_at (index - 1) value rest with
      | None -> None
      | Some rest -> Some (head :: rest))

let alter_txinfo_field field value = function
  | U.Constr
      ( context_tag,
        [ U.Constr (txinfo_tag, fields); redeemer; purpose ] ) -> (
      match replace_at field value fields with
      | Some fields ->
          U.Constr
            (context_tag, [ U.Constr (txinfo_tag, fields); redeemer; purpose ])
      | None -> assert_failure "TxInfo field index out of range")
  | _ -> assert_failure "fixture is not a ScriptContext Constr"

let txout addr lovelace =
  Fx.data_teaching_txout ~address:addr ~lovelace ()

let with_outputs outs ctx =
  alter_txinfo_field Pv3.TxInfo.outputs (U.DataList outs) ctx

let with_signatories signers ctx =
  alter_txinfo_field Pv3.TxInfo.signatories
    (U.DataList (List.map (fun s -> U.B (Bytes.of_string s)) signers))
    ctx

let just_datum datum = data_constr Pv3.Maybe.just_tag [ datum ]

let spending_script_info datum =
  data_constr Pv3.ScriptInfo.spending_tag
    [
      data_constr 0
        [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum;
    ]

let with_script_info script_info = function
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext Constr"

let minting_script_info =
  data_constr Pv3.ScriptInfo.minting_tag
    [ U.B (Bytes.of_string (String.make 28 'p')) ]

let paid_datum ?(ben = ben28) ?(cust = other28) ?(deadline = 1000)
    ?(minimum = 40) () =
  data_constr 0
    [
      U.B (Bytes.of_string ben);
      U.B (Bytes.of_string cust);
      data_i deadline;
      data_i minimum;
    ]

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

(* (label, outputs, expected verdict) with the beneficiary present and
   validity 1000. *)
let battery =
  [
    ("exact", [ txout ben28 40 ], Accept);
    ("over", [ txout ben28 100 ], Accept);
    ("split", [ txout ben28 25; txout ben28 15 ], Accept);
    ("under", [ txout ben28 39 ], Reject);
    ("wrong-cred", [ txout other28 40 ], Reject);
    ("empty", [], Reject);
  ]

let run_battery ~label uplc =
  List.iter
    (fun (name, outs, want) ->
      let arg = arg_of_data (with_outputs outs (base_ctx ())) in
      assert_verdict (label ^ "/" ^ name) want (evaluate (label ^ "/" ^ name) uplc arg))
    battery

(* ------------------------------------------------------------------ *)
(* Cells.                                                             *)
(* ------------------------------------------------------------------ *)

let test_paid_accepts_exact _ =
  let owner_hex = encode_hex (Bytes.of_string ben28) in
  let uplc_default =
    compile_cli ~label:"locked/default" ~opt:"" (locked_claim_src owner_hex)
  in
  run_battery ~label:"locked/default" uplc_default;
  let uplc_o1 =
    compile_cli ~label:"locked/-O1" ~opt:"1" (locked_claim_src owner_hex)
  in
  run_battery ~label:"locked/-O1" uplc_o1

let test_paid_twin_agrees _ =
  (* Lane 88 r22: the older-route claim stem is retired at default and
     -O1 (located 1:1 PASC-SURFACE-RETIRED, no artifact); the locked
     side keeps the whole battery against the expected table. *)
  let owner_hex = encode_hex (Bytes.of_string ben28) in
  assert_cli_retired ~label:"twin/default" ~opt:""
    (twin_claim_src owner_hex);
  assert_cli_retired ~label:"twin/-O1" ~opt:"1" (twin_claim_src owner_hex);
  let locked_default =
    compile_cli ~label:"locked/default" ~opt:"" (locked_claim_src owner_hex)
  in
  let locked_o1 =
    compile_cli ~label:"locked/-O1" ~opt:"1" (locked_claim_src owner_hex)
  in
  run_battery ~label:"locked/default" locked_default;
  run_battery ~label:"locked/-O1" locked_o1

let test_paid_dedup_agrees _ =
  (* Per-output sums (lane 97 user decision 2026-11-14): serialized-
     identical outputs count every output — two identical 25-lovelace
     outputs sum to 50, above the 40 minimum. The older-route twin is
     retired (pinned in test_paid_twin_agrees). *)
  let owner_hex = encode_hex (Bytes.of_string ben28) in
  let locked = compile_cli ~label:"locked/default" ~opt:"" (locked_claim_src owner_hex) in
  let locked_o1 = compile_cli ~label:"locked/-O1" ~opt:"1" (locked_claim_src owner_hex) in
  let arg =
    arg_of_data
      (with_outputs [ txout ben28 25; txout ben28 25 ] (base_ctx ()))
  in
  (* Every output counts: 50 above the 40 minimum accepts. *)
  assert_verdict "dedup/locked/default" Accept
    (evaluate "dedup/locked/default" locked arg);
  assert_verdict "dedup/locked/-O1" Accept
    (evaluate "dedup/locked/-O1" locked_o1 arg)

let test_paid_malformed_and_purpose _ =
  (* Malformed outputs and non-spending purposes reject on the locked
     route: fail closed. The older-route twin is retired (pinned in
     test_paid_twin_agrees). *)
  let owner_hex = encode_hex (Bytes.of_string ben28) in
  let locked = compile_cli ~label:"locked/default" ~opt:"" (locked_claim_src owner_hex) in
  let malformed =
    arg_of_data
      (with_outputs [ data_constr 9 []; txout ben28 40 ] (base_ctx ()))
  in
  assert_verdict "malformed/locked" Reject
    (evaluate "malformed/locked" locked malformed);
  let minting =
    arg_of_data
      (with_outputs [ txout ben28 40 ]
         (with_script_info minting_script_info (base_ctx ())))
  in
  assert_verdict "purpose/locked" Reject
    (evaluate "purpose/locked" locked minting)

let with_redeemer redeemer = function
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext Constr"

let datum_ctx ?(redeemer = data_constr 0 []) ~ben ~minimum outs =
  with_outputs outs
    (with_redeemer redeemer
       (with_script_info
          (spending_script_info (paid_datum ~ben ~minimum ()))
          (base_ctx ())))

let test_paid_datum_operands _ =
  (* Lane 88 r22: the older-route datum twin is retired at default and
     -O1 (located 1:1 PASC-SURFACE-RETIRED, no artifact); the locked
     datum legs keep the expected table. *)
  assert_cli_retired ~label:"twin-datum/default" ~opt:"" twin_datum_src;
  assert_cli_retired ~label:"twin-datum/-O1" ~opt:"1" twin_datum_src;
  let locked = compile_cli ~label:"locked-datum/default" ~opt:"" locked_datum_src in
  let locked_o1 = compile_cli ~label:"locked-datum/-O1" ~opt:"1" locked_datum_src in
  let rows =
    [
      ("accept", datum_ctx ~ben:ben28 ~minimum:40 [ txout ben28 40 ], Accept);
      ( "underpaid-output",
        datum_ctx ~ben:ben28 ~minimum:40 [ txout ben28 39 ],
        Reject );
      ( "raised-minimum",
        datum_ctx ~ben:ben28 ~minimum:41 [ txout ben28 40 ],
        Reject );
      ( "wrong-ben",
        datum_ctx ~ben:other28 ~minimum:40 [ txout ben28 40 ],
        Reject );
      ( "cancel-redeemer",
        datum_ctx ~redeemer:(data_constr 1 []) ~ben:ben28 ~minimum:40
          [ txout ben28 40 ],
        Reject );
    ]
  in
  List.iter
    (fun (name, ctx, want) ->
      let arg = arg_of_data ctx in
      assert_verdict ("datum/locked/default/" ^ name) want
        (evaluate ("datum/locked/default/" ^ name) locked arg);
      assert_verdict ("datum/locked/-O1/" ^ name) want
        (evaluate ("datum/locked/-O1/" ^ name) locked_o1 arg))
    rows

let test_paid_or_terminal _ =
  (* An or-left value leg runs the right branch on mismatch (B1): a
     mismatching value with a satisfied right branch accepts. *)
  let owner_hex = encode_hex (Bytes.of_string ben28) in
  let uplc = compile_cli ~label:"or/default" ~opt:"" (locked_or_src owner_hex) in
  assert_verdict "or/value-false/signed" Accept
    (evaluate "or/value-false/signed" uplc
       (arg_of_data (with_outputs [ txout ben28 39 ] (base_ctx ()))));
  assert_verdict "or/value-true/signed" Accept
    (evaluate "or/value-true/signed" uplc
       (arg_of_data (with_outputs [ txout ben28 40 ] (base_ctx ()))));
  let uplc_o1 = compile_cli ~label:"or/-O1" ~opt:"1" (locked_or_src owner_hex) in
  assert_verdict "or/-O1/value-false/signed" Accept
    (evaluate "or/-O1/value-false/signed" uplc_o1
       (arg_of_data (with_outputs [ txout ben28 39 ] (base_ctx ()))));
  (* Both disjuncts false still rejects. *)
  assert_verdict "or/value-false/unsigned" Reject
    (evaluate "or/value-false/unsigned" uplc
       (arg_of_data
          (with_signatories []
             (with_outputs [ txout ben28 39 ] (base_ctx ())))))

(* + connective matrix (B1): [not] and [if]/[else] over the value leg
   run the [fail] continuation on a below-minimum verdict — default
   and -O1, pinned pluc. *)
let not_src owner_hex =
  Printf.sprintf
    {|program PaidNot;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

const
  ben: PaymentKeyHash = PaymentKeyHash('%s');

begin
  require(not ValuePaidToAtLeast(ctx.TxInfo, ben, 40));
  accept
end.|} owner_hex

(* Lane 88 r13 (ADDENDUM 8(1), audit): the if-shape carries the
   Spending cast for its SignedBy arm. *)
let if_src owner_hex =
  Printf.sprintf
    {|program PaidIf;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

const
  ben: PaymentKeyHash = PaymentKeyHash('%s');

var
  Spend: PlutusV3.SpendingScript;

begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  if ValuePaidToAtLeast(ctx.TxInfo, ben, 40) then accept
  else require(SignedBy(ctx.TxInfo, ben));
  accept
end.|} owner_hex

let test_paid_connectives _ =
  let owner_hex = encode_hex (Bytes.of_string ben28) in
  let run label uplc' outs signers want =
    let arg =
      arg_of_data (with_signatories signers (with_outputs outs (base_ctx ())))
    in
    assert_verdict label want (evaluate label uplc' arg)
  in
  let check opt =
    let tag = if opt = "" then "" else "-O1" in
    let n = compile_cli ~label:("not" ^ tag) ~opt (not_src owner_hex) in
    let i = compile_cli ~label:("if" ^ tag) ~opt (if_src owner_hex) in
    (* [not]: unpaid accepts, paid rejects. *)
    run ("not" ^ tag ^ "/unpaid-accepts") n [ txout ben28 39 ] [ ben28 ]
      Accept;
    run ("not" ^ tag ^ "/empty-accepts") n [] [ ben28 ] Accept;
    run ("not" ^ tag ^ "/paid-rejects") n [ txout ben28 40 ] [ ben28 ] Reject;
    (* [if]: paid runs the then branch, unpaid falls to the else. *)
    run ("if" ^ tag ^ "/paid-accepts") i [ txout ben28 40 ] [] Accept;
    run ("if" ^ tag ^ "/unpaid+signed-accepts") i [ txout ben28 39 ] [ ben28 ]
      Accept;
    run ("if" ^ tag ^ "/unpaid+unsigned-rejects") i [ txout ben28 39 ] []
      Reject
  in
  check "";
  check "1"

let test_paid_negative_minimum _ =
  assert_cli_refuses ~label:"negative minimum" ~code:"PASC-EP-E008"
    (neg_shell "ValuePaidToAtLeast(ctx.TxInfo, ben, -1)")

let test_paid_operand_kinds _ =
  assert_cli_refuses ~label:"bytes minimum" ~code:"PASC-EP-E008"
    (neg_shell "ValuePaidToAtLeast(ctx.TxInfo, ben, 'forty')");
  assert_cli_refuses ~label:"int beneficiary" ~code:"PASC-EP-E008"
    (neg_shell "ValuePaidToAtLeast(ctx.TxInfo, 40, 40)")

let test_paid_arity _ =
  assert_cli_refuses ~label:"two operands" ~code:"PASC-EP-E008"
    (neg_shell "ValuePaidToAtLeast(ctx.TxInfo, ben)")

let test_paid_exemplar _ =
  (* Lane 88 r22: the verbatim original (older route) is retired at
     default and -O1 (located 1:1 PASC-SURFACE-RETIRED, no artifact).
     The enrolled FC05 claim stem rewrite (locked) keeps the battery. *)
  assert_bool "enrolled FC05 claim rewrite exists" (Sys.file_exists fc05_claim_path);
  let src = read_file fc05_claim_path in
  assert_bool "rewrite reads the locked value view"
    (contains src "ValuePaidToAtLeast(ctx.TxInfo, ben, 40)");
  let uplc = compile_cli ~label:"fc05/default" ~opt:"" src in
  let uplc_o1 = compile_cli ~label:"fc05/-O1" ~opt:"1" src in
  let ben_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b" in
  assert_cli_retired ~label:"verbatim original/default" ~opt:""
    (twin_claim_src ben_hex);
  assert_cli_retired ~label:"verbatim original/-O1" ~opt:"1"
    (twin_claim_src ben_hex);
  let at_ben outs =
    let hex_bytes hex =
      let n = String.length hex / 2 in
      let b = Bytes.create n in
      for i = 0 to n - 1 do
        Bytes.set b i (Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2)))
      done;
      Bytes.to_string b
    in
    let ben = hex_bytes ben_hex in
    with_outputs
      (List.map (fun lovelace -> txout ben lovelace) outs)
      (with_signatories [ ben ] (base_ctx ()))
  in
  List.iter
    (fun (name, _outs, want) ->
      let outs =
        match name with
        | "exact" -> [ 40 ]
        | "over" -> [ 100 ]
        | "split" -> [ 25; 15 ]
        | "under" -> [ 39 ]
        | "wrong-cred" -> [ 40 ]
        | "empty" -> []
        | _ -> assert_failure ("unknown battery row " ^ name)
      in
      let arg =
        match name with
        | "wrong-cred" ->
            arg_of_data
              (with_outputs [ txout other28 40 ]
                 (with_signatories [ other28 ] (base_ctx ())))
        | _ -> arg_of_data (at_ben outs)
      in
      assert_verdict ("exemplar/default/" ^ name) want
        (evaluate ("exemplar/default/" ^ name) uplc arg);
      assert_verdict ("exemplar/-O1/" ^ name) want
        (evaluate ("exemplar/-O1/" ^ name) uplc_o1 arg))
    battery

let () =
  run_test_tt_main
    ("test-ep-value-paid"
    >::: [
           "paid: exact/over/split accept, rest reject (default, -O1)"
           >:: test_paid_accepts_exact;
           "paid: older-route twin retired, locked battery holds"
           >:: test_paid_twin_agrees;
           "paid: duplicate outputs count on the locked route"
           >:: test_paid_dedup_agrees;
           "paid: malformed and purpose reject on the locked route"
           >:: test_paid_malformed_and_purpose;
           "paid: datum twin retired, locked operands hold"
           >:: test_paid_datum_operands;
           "paid: or-left runs the right branch on mismatch"
           >:: test_paid_or_terminal;
           "paid: not/if over the value leg (B1)"
           >:: test_paid_connectives;
           "paid: negative minimum refused" >:: test_paid_negative_minimum;
           "paid: operand kinds refused" >:: test_paid_operand_kinds;
           "paid: arity refused" >:: test_paid_arity;
           "paid: FC05 claim rewrite holds, original retired"
           >:: test_paid_exemplar;
         ])
