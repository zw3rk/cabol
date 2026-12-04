(* EP-PASCARD capability 5 — redeemer sha256 (FAM-1 parity row 5).
   Locked [require(Sha256(ctx.TxInfo, '<64-hex>'));] reuses the shared
   backend's hash-compare walk through its leaf seam: the preimage is
   the redeemer itself (projected out of the context and unBData'd
   with no length gate, like the older route's general walk and
   capability 2); the digest binds from the locked operand (a quoted
   literal, a declared const, a Bytes28 datum field or a PaymentKeyHash
   script parameter) decoded by the older route's digest rule (64 hex
   characters to the 32-byte digest, 28 raw bytes passthrough
   fail-closed, anything else refused). The fragment computes
   sha2_256 over the bound preimage and compares it with the bound
   digest — the same walk the older route's FC06 named fragment uses.
   Like [case] (capability 1), the value leg (capability 3) and the
   mint legs (capability 4) the sha256 leg is terminal: mismatch and
   malformed shapes reject without running the [fail] continuation, so
   sha256 legs under connectives stay fail-closed (the older routes
   have no boolean connectives over legs — every old leg is terminal
   too). Only sha256 exists on the older routes (no blake/keccak/sha3
   in src); the CU-001 header records blake2b as a gap.
   No tracked program is rewritten in this commit: every tracked
   sha256 program also needs capability 6 (StartsAfter — FC06, CU-021,
   CU-057) or a field-0 preimage read the locked surface does not do
   yet (the FC06 named shape); the datum-digest corpus units (CU-022,
   CU-024, CU-141, CU-142) fail on the older route (E022), so no
   older-route twin exists for them. Their rewrites land in item 4.
   Tests (cells, all through the pinned pluc under direnv):
   + sha256_literal_battery[_o1] — the locked R2 literal hashlock
     accepts the "secret" preimage and rejects other/empty/Constr/int
     redeemers (default, -O1).
   + sha256_twin_retired — the older-route twin (the verbatim
     gen6-style [Context.Redeemer.Sha256] program) is retired
     (located 1:1 PASC-SURFACE-RETIRED, no artifact, at default
     and -O1); the locked literal keeps the whole battery plus the
     envelope rows against the expected table (default, -O1).
   + sha256_const_retired — the older-route const twin is retired
     (located 1:1 PASC-SURFACE-RETIRED, no artifact, at default
     and -O1); the locked 56-zero const digest in a Go/Nope case
     keeps the fail-closed rows (the Go arm never accepts; Nope
     accepts) plus the envelope rows (default, -O1).
   + sha256_datum_loosening — a Bytes28 datum digest compiles
     fail-closed on the locked route while the same older-route
     shape is retired (located 1:1 PASC-SURFACE-RETIRED, no
     artifact, at default and -O1)
     (the cap-4 mint spending-gate precedent: the loosening was
     one-directional, no accepted program changes verdict).
   + sha256_or_terminal — an or-left sha256 leg stays fail-closed: a
     mismatching preimage with a satisfied right branch still rejects,
     while a satisfied right branch with a mismatching left accepts.
   − sha256_refusals — located checker refusals (E008 on locked, E005
     on quoted key slots; the older-route odd-hex and flat-const
     digests are retired), no artifact.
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
  let src_path = Filename.temp_file "ep_sha256_src" ".pascard" in
  let uplc_path = Filename.temp_file "ep_sha256_uplc" ".uplc" in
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
   empty stdout, no artifact (including no .uplc.map), and the single
   located 1:1 [PASC-SURFACE-RETIRED] naming the locked form. *)
(* Lane 88 r22: the older route is retired — every older-surface
   source refuses this way at default and -O1. *)
let assert_cli_retired ~label ~opt src =
  let src_path = Filename.temp_file "ep_sha256_ret" ".pascard" in
  let uplc_path = src_path ^ ".uplc" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove src_path with Sys_error _ -> ());
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove (uplc_path ^ ".map") with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_sha256_ret" ".out" in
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
      assert_bool (label ^ ": no .uplc.map artifact")
        (not (Sys.file_exists (uplc_path ^ ".map"))))

(* Refuse [src] at the public CLI; the stderr must carry [code]. *)
let assert_cli_refuses ~label ~code ?message src =
  let src_path = Filename.temp_file "ep_sha256_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_sha256_neg" ".out" in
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
  assert_bool "pluc is required for sha256 cells"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ep-sha256-pluc" ".stdout" in
  let err_path = Filename.temp_file "ep-sha256-pluc" ".stderr" in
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
  let uplc_path = Filename.temp_file "ep-sha256-uplc" ".uplc" in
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

(* SHA-256 of ASCII "secret" (the gen6 test vector). *)
let secret_hex =
  "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

(* Locked R2 hashlock: no casts, the digest is a quoted 64-hex
   literal. *)
let locked_literal_src =
  Printf.sprintf
    {|program Cap5Hashlock;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(Sha256(ctx.TxInfo, '%s'));
  accept
end.|} secret_hex

(* Older-route twin: the verbatim gen6-style general sha256 leg, with
   the spending purpose explicit (flat older-route programs default to
   spending; the locked battery programs cast SpendingScript, so the
   pair is purpose-faithful). *)
let twin_literal_src =
  Printf.sprintf
    {|program AnyLock;
params Context
purpose spending
begin
  require Context.Redeemer.Sha256("%s");
  accept
end.
|} secret_hex

(* Locked const-digest hashlock in a case arm: the 56-zero
   PaymentKeyHash const is 28 raw bytes, so the Go leg is
   unsatisfiable but fail-closed (the arm gate and the unBData fault
   both reject); Nope accepts. This also covers sha256 inside a
   dispatch arm. *)
let locked_const_src =
  {|program Cap5ConstHashlock;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  lock: PaymentKeyHash = PaymentKeyHash('00000000000000000000000000000000000000000000000000000000');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0:
      require(Sha256(ctx.TxInfo, lock));
      accept;
    constr 1:
      accept;
  end;
end.|}

(* Older-route const twin: the same Go/Nope case through the general
   case-arm walk (the const decodes to 28 bytes, fail-closed). A flat
   const require is refused on the older route (the teaching walk
   needs a hex-decodable digest); the case arm is the twin anchor
   for const semantics. *)
let twin_const_src =
  {|program AnyConstLock;
params Context
purpose spending
const lock: PaymentKeyHash = "00000000000000000000000000000000000000000000000000000000";
type Act = (Go, No);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Redeemer.Sha256(lock);
    accept
  end;
  No: begin
    accept
  end
  end
end.
|}

(* Locked datum-digest hashlock: the SpendingScript cast opens the
   vesting-shaped datum and the digest reads its Bytes28 field. *)
let locked_datum_src =
  {|program Cap5DatumHashlock;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  GameDatum = record
    secret_hash: PaymentKeyHash;
    deadline: PosixTime;
  end;
var
  SpendScript: PlutusV3.SpendingScript;
  Game: GameDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;

  Game :=
    SpendScript.Datum as GameDatum;

  require(Sha256(ctx.TxInfo, Game.secret_hash));
  accept
end.|}

(* Older-route datum twin: refused at compile time (PASC-P5-E022) —
   only the FC06 named fragment reads datum digests there. *)
let twin_datum_src =
  {|program AnyDatumLock;
params Context
type GameDatum record
  secret_hash: PaymentKeyHash;
  deadline: Integer;
end;
begin
  require Context.Redeemer.Sha256(Datum.secret_hash);
  accept
end.
|}

(* Older-route odd-hex twin: refused at compile time (PASC-P5-E022). *)
let twin_odd_hex_src =
  {|program BadSha256;
params Context
begin
  require Context.Redeemer.Sha256("x");
  accept
end.
|}

(* Older-route flat const twin: refused at compile time (PASC-P5-E022) —
   the teaching walk needs a hex-decodable digest, so only case arms
   admit const digests there. *)
let twin_flat_const_src =
  {|program AnyFlatConstLock;
params Context
purpose spending
const lock: PaymentKeyHash = "00000000000000000000000000000000000000000000000000000000";
begin
  require Context.Redeemer.Sha256(lock);
  accept
end.
|}

(* Locked or-left shape (B1): a mismatching sha256 runs the [fail]
   continuation, so a satisfied right branch accepts; a mismatching
   sha256 with an unsatisfied right branch still rejects. *)
(* Lane 88 r13 (ADDENDUM 8(1), audit): the or-shape carries the
   Spending cast for its SignedBy arm; Sha256 alone stays cast-free. *)
let locked_or_src ben_hex =
  Printf.sprintf
    {|program HashOr;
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
  require(Sha256(ctx.TxInfo, '%s') or SignedBy(ctx.TxInfo, ben));
  accept
end.|} ben_hex secret_hex

let neg_shell cond =
  Printf.sprintf
    {|program ShaNeg;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(%s);
  accept
end.|} cond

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

(* Spending ScriptContext with the redeemer replaced by [redeemer]. *)
let spending_ctx ?(signatories = [ "ben" ]) ?(validity_lower = 0)
    ?(datum_beneficiary = "ben") ?(redeemer = U.B (Bytes.of_string "secret")) ()
    =
  let base =
    Fx.to_script_context_data ~signatories ~validity_lower
      (Fx.Spending
         {
           Fx.tx_id = "cap5-sha256";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 0;
           lovelace_have = 100;
           lovelace_need = 0;
           datum_beneficiary;
         })
  in
  match base with
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

let secret_bytes = Bytes.of_string "secret"
let other_bytes = Bytes.of_string "other"
let empty_bytes = Bytes.of_string ""
let constr_redeemer = U.Constr (Z.zero, [])
let int_redeemer = U.I Z.zero
let datum_bytes = String.make 28 'g'

(* (label, redeemer, expected verdict). *)
let battery =
  [
    ("secret preimage accepts", U.B secret_bytes, Accept);
    ("other bytes reject", U.B other_bytes, Reject);
    ("empty redeemer rejects", U.B empty_bytes, Reject);
    ("constr redeemer rejects", constr_redeemer, Reject);
    ("int redeemer rejects", int_redeemer, Reject);
  ]

let run_battery ~label uplc =
  List.iter
    (fun (name, redeemer, want) ->
      let arg = arg_of_data (spending_ctx ~redeemer ()) in
      assert_verdict (label ^ "/" ^ name) want
        (evaluate (label ^ "/" ^ name) uplc arg))
    battery

(* Lane 88 r12 (BL-1/B2): envelope rows on the secret accept shape.
   The older Spending route rejects a mistagged or resized TxInfo
   (audit); the checked twin's TxInfo stage agrees (the sha walks
   never touch TxInfo, so the stage carries the check). The R2 sha
   twins keep the Spending fragment guard, so wrong-purpose and
   malformed ScriptInfo reject exactly like the Spending-default
   older program; a non-Constr ScriptInfo faults the R2 unwrap at
   default and rejects named at -O1 (verdict Reject either way).
   Uniform on every artifact (default and -O1 share the row list).
   [~base] is the program's accept shape (the literal battery's secret
   redeemer; the const battery's Nope arm). *)
let run_envelope_battery ~label ~base uplc =
  let txinfo_fields ctx =
    match ctx with
    | U.Constr (_, U.Constr (_, fields) :: _) -> fields
    | _ -> assert_failure (label ^ ": TxInfo not Constr")
  in
  let with_txinfo tx ctx =
    match ctx with
    | U.Constr (sc_tag, _ :: sc_rest) -> U.Constr (sc_tag, tx :: sc_rest)
    | _ -> assert_failure (label ^ ": ScriptContext not Constr")
  in
  let si_fields ctx =
    match ctx with
    | U.Constr (_, [ _; _; U.Constr (_, fields) ]) -> fields
    | _ -> assert_failure (label ^ ": ScriptInfo not Constr")
  in
  let with_si si ctx =
    match ctx with
    | U.Constr (sc_tag, [ tx; rd; _ ]) -> U.Constr (sc_tag, [ tx; rd; si ])
    | _ -> assert_failure (label ^ ": ScriptContext not Constr")
  in
  let drop_last fs =
    match List.rev fs with _ :: rest -> List.rev rest | [] -> []
  in
  let tfields = txinfo_fields base in
  let sfields = si_fields base in
  let tx tag fs =
    arg_of_data
      (with_txinfo (U.Constr (Z.of_int tag, fs)) base)
  in
  let si tag fs =
    arg_of_data (with_si (U.Constr (Z.of_int tag, fs)) base)
  in
  let policy28 = U.B (Bytes.make 28 'p') in
  let cred28 = U.Constr (Z.zero, [ U.B (Bytes.make 28 'q') ]) in
  List.iter
    (fun (name, arg) ->
      assert_verdict (label ^ "/" ^ name) Reject
        (evaluate (label ^ "/" ^ name) uplc arg))
    [
      ("envelope-txinfo-tag1", tx 1 tfields);
      ("envelope-txinfo-arity15", tx 0 (drop_last tfields));
      ("envelope-txinfo-arity17", tx 0 (tfields @ [ U.I Z.zero ]));
      ( "envelope-txinfo-int",
        arg_of_data (with_txinfo (U.I (Z.of_int 7)) base) );
      ("envelope-si-minting", si 0 [ policy28 ]);
      ("envelope-si-rewarding", si 2 [ cred28 ]);
      ("envelope-si-arity-plus1", si 1 (sfields @ [ U.I Z.zero ]));
      ("envelope-si-arity-minus1", si 1 (drop_last sfields));
      ( "envelope-si-int",
        arg_of_data (with_si (U.I (Z.of_int 7)) base) );
    ]

(* ------------------------------------------------------------------ *)
(* Cells.                                                             *)
(* ------------------------------------------------------------------ *)

(* + locked literal battery, default. *)
let test_sha256_literal_battery _ =
  let uplc = compile_cli ~label:"locked literal" ~opt:"" locked_literal_src in
  run_battery ~label:"locked-default" uplc

(* + locked literal battery, -O1. *)
let test_sha256_literal_battery_o1 _ =
  let uplc = compile_cli ~label:"locked literal -O1" ~opt:"1" locked_literal_src in
  run_battery ~label:"locked-O1" uplc

(* + older-route twin retired (default and -O1): the verbatim
   gen6-style twin refuses with located 1:1 PASC-SURFACE-RETIRED and
   no artifact; the locked literal keeps the whole battery plus the
   envelope rows against the expected table. *)
let test_sha256_twin_agrees _ =
  (* Lane 88 r22: the older-route twin retires at default and -O1;
     the locked side keeps the whole battery. *)
  assert_cli_retired ~label:"twin/default" ~opt:"" twin_literal_src;
  assert_cli_retired ~label:"twin/-O1" ~opt:"1" twin_literal_src;
  let uplc = compile_cli ~label:"locked literal" ~opt:"" locked_literal_src in
  run_battery ~label:"locked-default" uplc;
  run_envelope_battery ~label:"locked-default" ~base:(spending_ctx ()) uplc;
  let uplc1 = compile_cli ~label:"locked literal -O1" ~opt:"1" locked_literal_src in
  run_battery ~label:"locked-O1" uplc1;
  run_envelope_battery ~label:"locked-O1" ~base:(spending_ctx ()) uplc1

(* + const-digest fail-closed on locked, retired on the older
   route: the 56-zero const is 28 raw bytes, so the Go arm never
   accepts (the arm gate rejects a payload, unBData faults on an
   empty Constr); the Nope arm accepts. Non-Constr redeemers reject.
   The older-route const twin retires at default and -O1. *)
let test_sha256_const_fail_closed _ =
  (* Lane 88 r22: the older-route const twin retires at default and
     -O1 (located 1:1 PASC-SURFACE-RETIRED, no artifact); the locked
     const case keeps the fail-closed rows. *)
  assert_cli_retired ~label:"twin const/default" ~opt:"" twin_const_src;
  assert_cli_retired ~label:"twin const/-O1" ~opt:"1" twin_const_src;
  let locked = compile_cli ~label:"locked const" ~opt:"" locked_const_src in
  let locked1 = compile_cli ~label:"locked const -O1" ~opt:"1" locked_const_src in
  List.iter
    (fun (name, redeemer, want) ->
      let arg = arg_of_data (spending_ctx ~redeemer ()) in
      assert_verdict ("locked-const/" ^ name) want
        (evaluate ("locked-const/" ^ name) locked arg);
      assert_verdict ("locked-const-O1/" ^ name) want
        (evaluate ("locked-const-O1/" ^ name) locked1 arg))
    [
      ("go-empty-rejects", U.Constr (Z.zero, []), Reject);
      ( "go-payload-rejects",
        U.Constr (Z.zero, [ U.B secret_bytes ]),
        Reject );
      ("nope-accepts", U.Constr (Z.of_int 1, []), Accept);
      ("bare-bytes-reject", U.B secret_bytes, Reject);
      ("int-reject", int_redeemer, Reject);
    ];
  (* Lane 88 r12 (BL-1/B2): envelope rows on the Nope accept shape. *)
  let nope_base = spending_ctx ~redeemer:(U.Constr (Z.of_int 1, [])) () in
  run_envelope_battery ~label:"locked-const" ~base:nope_base locked;
  run_envelope_battery ~label:"locked-const-O1" ~base:nope_base locked1

(* + datum-digest loosening: the locked route compiles the Bytes28
   datum digest fail-closed (nothing accepts); the same older-route
   shape is retired (located 1:1 PASC-SURFACE-RETIRED, no artifact,
   at default and -O1) — only the FC06 named fragment read datum
   digests there. *)
let test_sha256_datum_loosening _ =
  let uplc = compile_cli ~label:"locked datum" ~opt:"" locked_datum_src in
  let uplc1 = compile_cli ~label:"locked datum -O1" ~opt:"1" locked_datum_src in
  List.iter
    (fun (name, redeemer) ->
      let arg =
        arg_of_data (spending_ctx ~datum_beneficiary:datum_bytes ~redeemer ())
      in
      assert_verdict ("locked-datum/" ^ name) Reject
        (evaluate ("locked-datum/" ^ name) uplc arg);
      assert_verdict ("locked-datum-O1/" ^ name) Reject
        (evaluate ("locked-datum-O1/" ^ name) uplc1 arg))
    [
      ("secret", U.B secret_bytes);
      ("other", U.B other_bytes);
      ("empty", U.B empty_bytes);
    ];
  (* Lane 88 r22: the older-route datum shape retires at default
     and -O1 (located 1:1 PASC-SURFACE-RETIRED, no artifact). *)
  assert_cli_retired ~label:"older datum digest retired" ~opt:""
    twin_datum_src;
  assert_cli_retired ~label:"older datum digest retired -O1" ~opt:"1"
    twin_datum_src

(* + or-left composes (B1): a mismatching sha256 with a satisfied right
   branch accepts (the right branch runs), while a mismatching sha256
   with an unsatisfied right branch still rejects. *)
let test_sha256_or_terminal _ =
  let ben_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b" in
  let decode_hex s =
    match Cabol_backend.Residual_line_dsl.decode_hex s with
    | Some bytes -> Bytes.to_string bytes
    | None -> failwith "ben is not hex"
  in
  let ben = decode_hex ben_hex in
  let uplc = compile_cli ~label:"locked or" ~opt:"" (locked_or_src ben_hex) in
  let uplc1 = compile_cli ~label:"locked or -O1" ~opt:"1" (locked_or_src ben_hex) in
  let run label uplc' signatories redeemer want =
    let arg = arg_of_data (spending_ctx ~signatories ~redeemer ()) in
    assert_verdict label want (evaluate label uplc' arg)
  in
  (* Mismatching preimage + present signer: the or-left sha256 runs
     the right branch, so accepts. *)
  run "or/mismatch+signer-accepts" uplc [ ben ] (U.B other_bytes) Accept;
  run "or-O1/mismatch+signer-accepts" uplc1 [ ben ] (U.B other_bytes) Accept;
  (* Mismatching preimage + absent signer: rejects. *)
  run "or/mismatch+nosigner-rejects" uplc [] (U.B other_bytes) Reject;
  (* Matching preimage + absent signer: the left leg accepts. *)
  run "or/match+nosigner-accepts" uplc [] (U.B secret_bytes) Accept

(* + connective matrix (B1): [not] and [if]/[else] over the sha256 leg
   run the [fail] continuation on mismatch, and the reverse [or] order
   composes — default and -O1, pinned pluc. *)
let test_sha256_connectives _ =
  let ben_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b" in
  let decode_hex s =
    match Cabol_backend.Residual_line_dsl.decode_hex s with
    | Some bytes -> Bytes.to_string bytes
    | None -> failwith "ben is not hex"
  in
  let ben = decode_hex ben_hex in
  let not_src =
    Printf.sprintf
      {|program ShaNot;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(not Sha256(ctx.TxInfo, '%s'));
  accept
end.|} secret_hex
  in
  (* Lane 88 r13 (ADDENDUM 8(1), audit): both shapes carry the
     Spending cast for their SignedBy arm. *)
  let if_src =
    Printf.sprintf
      {|program ShaIf;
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
  if Sha256(ctx.TxInfo, '%s') then accept
  else require(SignedBy(ctx.TxInfo, ben));
  accept
end.|} ben_hex secret_hex
  in
  let or_rev_src =
    Printf.sprintf
      {|program ShaOrRev;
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
  require(SignedBy(ctx.TxInfo, ben) or Sha256(ctx.TxInfo, '%s'));
  accept
end.|} ben_hex secret_hex
  in
  let run label uplc' signatories redeemer want =
    let arg = arg_of_data (spending_ctx ~signatories ~redeemer ()) in
    assert_verdict label want (evaluate label uplc' arg)
  in
  let check opt =
    let tag = if opt = "" then "" else "-O1" in
    let n = compile_cli ~label:("not" ^ tag) ~opt not_src in
    let i = compile_cli ~label:("if" ^ tag) ~opt if_src in
    let r = compile_cli ~label:("or-rev" ^ tag) ~opt or_rev_src in
    (* [not]: mismatch accepts, match rejects. *)
    run ("not" ^ tag ^ "/mismatch-accepts") n [] (U.B other_bytes) Accept;
    run ("not" ^ tag ^ "/match-rejects") n [] (U.B secret_bytes) Reject;
    (* [if]: match runs the then branch, mismatch falls to the else. *)
    run ("if" ^ tag ^ "/match-accepts") i [] (U.B secret_bytes) Accept;
    run ("if" ^ tag ^ "/mismatch+signer-accepts") i [ ben ]
      (U.B other_bytes) Accept;
    run ("if" ^ tag ^ "/mismatch+nosigner-rejects") i [] (U.B other_bytes)
      Reject;
    (* Reverse [or]: either true disjunct accepts. *)
    run ("or-rev" ^ tag ^ "/mismatch+signer-accepts") r [ ben ]
      (U.B other_bytes) Accept;
    run ("or-rev" ^ tag ^ "/match+nosigner-accepts") r [] (U.B secret_bytes)
      Accept;
    run ("or-rev" ^ tag ^ "/mismatch+nosigner-rejects") r [] (U.B other_bytes)
      Reject
  in
  check "";
  check "1"

(* − located checker refusals, no artifact. *)
let test_sha256_refusals _ =
  assert_cli_refuses ~label:"short literal digest" ~code:"PASC-EP-E008"
    (neg_shell (Printf.sprintf "Sha256(ctx.TxInfo, 'secret')"));
  assert_cli_refuses ~label:"64-char non-hex digest" ~code:"PASC-EP-E008"
    (neg_shell
       (Printf.sprintf "Sha256(ctx.TxInfo, '%s')" (String.make 64 'z')));
  assert_cli_refuses ~label:"56-hex literal digest" ~code:"PASC-EP-E008"
    (neg_shell
       (Printf.sprintf "Sha256(ctx.TxInfo, '%s')" (String.make 56 '0')));
  assert_cli_refuses ~label:"integer digest" ~code:"PASC-EP-E008"
    (neg_shell "Sha256(ctx.TxInfo, 40)");
  assert_cli_refuses ~label:"redeemer digest" ~code:"PASC-EP-E008"
    (neg_shell "Sha256(ctx.TxInfo, ctx.Redeemer)");
  assert_cli_refuses ~label:"one operand" ~code:"PASC-EP-E008"
    (neg_shell "Sha256(ctx.TxInfo)");
  assert_cli_refuses ~label:"three operands" ~code:"PASC-EP-E008"
    (neg_shell
       (Printf.sprintf "Sha256(ctx.TxInfo, '%s', 40)" secret_hex));
  assert_cli_refuses ~label:"non-TxInfo first operand" ~code:"PASC-EP-E008"
    (neg_shell (Printf.sprintf "Sha256(ctx.Redeemer, '%s')" secret_hex));
  (* + B2: quoted strings are refused in key slots (SignedBy signer,
     ValuePaidToAtLeast beneficiary) with the decided E005 naming
     PaymentKeyHash('hex'); the sha256 digest slot keeps its literal
     rule (a digest is not a key). *)
  assert_cli_refuses ~label:"quoted signer" ~code:"PASC-P5-E005"
    ~message:"PaymentKeyHash"
    (neg_shell
       (Printf.sprintf "SignedBy(ctx.TxInfo, '%s')" (String.make 56 '0')));
  assert_cli_refuses ~label:"quoted beneficiary" ~code:"PASC-P5-E005"
    ~message:"PaymentKeyHash"
    (neg_shell "ValuePaidToAtLeast(ctx.TxInfo, 'abc', 1)");
  (* Lane 88 r22: the older-route digests retire at default and
     -O1 (located 1:1 PASC-SURFACE-RETIRED, no artifact). *)
  assert_cli_retired ~label:"older odd-hex digest retired" ~opt:""
    twin_odd_hex_src;
  assert_cli_retired ~label:"older odd-hex digest retired -O1" ~opt:"1"
    twin_odd_hex_src;
  assert_cli_retired ~label:"older flat const digest retired" ~opt:""
    twin_flat_const_src;
  assert_cli_retired ~label:"older flat const digest retired -O1" ~opt:"1"
    twin_flat_const_src

let suite =
  "ep-sha256"
  >::: [
         "locked literal battery accepts secret, rejects rest" >:: test_sha256_literal_battery;
         "locked literal battery agrees at -O1" >:: test_sha256_literal_battery_o1;
         "older-route twin retired, locked battery holds (default, -O1)"
         >:: test_sha256_twin_agrees;
         "const digest retired on twin, fail-closed on locked (default, -O1)"
         >:: test_sha256_const_fail_closed;
         "datum digest fail-closed on locked, retired on older"
         >:: test_sha256_datum_loosening;
         "or-left sha256 runs the right branch on mismatch"
         >:: test_sha256_or_terminal;
         "not/if/reverse-or over the sha256 leg (B1)"
         >:: test_sha256_connectives;
         "checker refusals (E008/E005 locked, older retired)"
         >:: test_sha256_refusals;
       ]

let () = run_test_tt_main suite
