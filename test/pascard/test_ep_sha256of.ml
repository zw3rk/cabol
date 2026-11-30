(* EP-PASCARD capability 11b — explicit-preimage Sha256Of (FAM-1 parity
   row 11) + FC06 enrollment (Lane 88 r22: older-route twins retire).

   Locked [require(Sha256Of(ctx.TxInfo, preimage, digest));] binds any
   bytes operand as the hashed value — a quoted literal, a declared
   const, a Bytes datum or redeemer field (the FC06 secret), a
   whole-redeemer read, or a key-hash script parameter — then reuses
   the shared backend's bounded sha256 walk through the same leaf seam
   as the whole-redeemer Sha256 leg (capability 5): the digest binds
   the same way (a quoted literal, a declared const, a Bytes28 or raw
   Bytes datum field, or a PaymentKeyHash script parameter decoded by
   the older route's digest rule). Only the preimage binding and the
   mismatch message differ. The older routes have no
   explicit-preimage form: whole-redeemer hashing is Sha256, and a
   datum digest only lowers through the FC06 family plan — so the
   field-preimage/datum-digest twin is the verbatim FC06 original,
   and the whole-redeemer twin is the verbatim flat general leg
   (Lane 88 r22: both twins retire with the located 1:1
   PASC-SURFACE-RETIRED refusal, no artifact, at default and -O1;
   the locked side keeps the whole battery against the expected
   table).

   FC06 enrollment: the rewritten port
   (examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard)
   keeps the exact constructor arities (Claim 1, Refund 0) and the
   same checks (sha256 + buyer on Claim, strict-after + seller on
   Refund); the verbatim older-route original stays inline below as
   the twin. Claim vectors cover match, wrong/empty/digest-as
   preimages, an int field, an empty Constr, buyer-absent, malformed
   and unknown actions, a missing datum and a wrong datum; refund
   vectors cover accept past the deadline, the strict boundary, early,
   and wrong-seller rows.

   Tests (cells, all through the pinned pluc under direnv):
   + claim_agrees[_o1] — the older-route FC06 twin retires
     (located 1:1 PASC-SURFACE-RETIRED, no artifact) while the
     rewritten port runs the claim vectors against the expected
     table (default, -O1).
   + refund_agrees[_o1] — the twin retires while the port runs the
     refund vectors against the expected table (default, -O1).
   + whole_parity — the verbatim older flat
     [Context.Redeemer.Sha256] twin retires while the locked
     explicit-preimage program runs the whole-redeemer vectors
     against the expected table (default, -O1).
   + lit_const — literal and const preimages accept against their own
     datum digests and reject against each other's (locked-only: the
     older surface has no explicit-preimage form; default, -O1).
   − refusals_operand / refusals_arity — located checker refusals
     (E008: int preimage, int datum-field preimage, bad-hex digest,
     redeemer-as-digest, arities 2 and 4, non-context first
     operand), no artifact. *)

open OUnit2

module Ctx = Ep_test_context
module U = Cabol_uplc.Uplc_ast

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

let fc06_path =
  repo_path "examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard"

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
  let src_path = Filename.temp_file "ep_sha256of_src" ".pascard" in
  let uplc_path = Filename.temp_file "ep_sha256of_uplc" ".uplc" in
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
  let src_path = Filename.temp_file "ep_sha256of_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_sha256of_neg" ".out" in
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

(* Retire [src] at the public CLI at [opt] ("" = default): nonzero exit,
   no artifact (and no .uplc.map), and the single located 1:1
   [PASC-SURFACE-RETIRED] naming the locked form. Lane 88 r22. *)
let assert_cli_retired ~label ~opt src =
  let src_path = Filename.temp_file "ep_sha256of_ret" ".pascard" in
  let uplc_path = src_path ^ ".uplc" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove src_path with Sys_error _ -> ());
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove (uplc_path ^ ".map") with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_sha256of_ret" ".out" in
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
      assert_bool (label ^ ": no artifact map")
        (not (Sys.file_exists (uplc_path ^ ".map"))))

let run_pluc uplc_path arg =
  assert_bool "pluc is required for sha256of cells"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ep-sha256of-pluc" ".stdout" in
  let err_path = Filename.temp_file "ep-sha256of-pluc" ".stderr" in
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
    (* Machine fault: unBData on non-bytes Data, or another structural
       fault. Fail closed on both routes. *)
    Reject
  else assert_failure (Printf.sprintf "%s: pluc error: %s" label blob)

let evaluate label uplc arg =
  let uplc_path = Filename.temp_file "ep-sha256of-uplc" ".uplc" in
  write_file uplc_path uplc;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () -> classify label (run_pluc uplc_path arg))

let assert_verdict label expected actual =
  let show = function Accept -> "accept" | Reject -> "reject" in
  assert_equal ~msg:label ~printer:show expected actual

(* ------------------------------------------------------------------ *)
(* Context battery.                                                   *)
(* ------------------------------------------------------------------ *)

let encode_hex bytes =
  let buf = Buffer.create (2 * Bytes.length bytes) in
  Bytes.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents buf

let seller28 = String.make 28 's'
let buyer28 = String.make 28 'b'
let other28 = String.make 28 'o'
let const28 = String.make 28 'c'
let deadline_ms = 2000

let secret = Bytes.of_string "open-sesame"
let hashlock = Cabol_common.Sha256.sha256_bytes secret
let wrong_lock = Bytes.of_string "not-the-hashlock-digest!!!!!!!!!!!!"
let const_lock = Cabol_common.Sha256.sha256_bytes (Bytes.of_string const28)

let htlc_datum lock =
  U.Constr
    ( Z.zero,
      [
        Ctx.bstr seller28;
        Ctx.bstr buyer28;
        U.B lock;
        Ctx.int deadline_ms;
      ] )

let claim redeemer_bytes = U.Constr (Z.zero, [ U.B redeemer_bytes ])
let refund = U.Constr (Z.one, [])

let fc06_ctx ~redeemer ~signatories ~lower ~datum () =
  Ctx.spending_data ~signatories ~validity_lower:lower ()
  |> (fun sc ->
       match sc with
       | U.Constr (tag, [ txinfo; _; script_info ]) ->
           U.Constr (tag, [ txinfo; redeemer; script_info ])
       | _ -> assert_failure "fixture is not a ScriptContext")
  |> Ctx.with_spending_datum datum

(* Render Data the way pluc parses an applied constant (old syntax:
   Constr/I/B/List/Map — see scripts/cost/contexts.py render_arg). *)
let rec render_data = function
  | U.Constr (tag, fields) ->
      Printf.sprintf "Constr %s [%s]" (Z.to_string tag)
        (String.concat ", " (List.map render_data fields))
  | U.I n -> Printf.sprintf "I %s" (Z.to_string n)
  | U.B bytes -> "B #" ^ encode_hex bytes
  | U.DataList ds ->
      Printf.sprintf "List [%s]" (String.concat ", " (List.map render_data ds))
  | U.Map pairs ->
      Printf.sprintf "Map [%s]"
        (String.concat ", "
           (List.map
              (fun (k, v) -> Printf.sprintf "(%s, %s)" (render_data k) (render_data v))
              pairs))

let arg_of_data d = Printf.sprintf "(con data (%s))" (render_data d)

(* ------------------------------------------------------------------ *)
(* Subjects.                                                          *)
(* ------------------------------------------------------------------ *)

(* Older-route twin: the verbatim FC06 original (family plan: Claim =
   field-0 preimage sha256 + buyer; Refund = strict-after + seller). *)
let twin_fc06_src =
  {|(** Family FC06 HTLC: one artifact, Constr Claim(preimage)/Refund redeemer
    dispatch, operands from Spending Just-datum
    [Constr 0 [seller, buyer, hashlock, deadline]]. Refund requires
    validity lower strictly after the datum deadline. *)

program FamilyHashlockPort;
params Context
type HashlockDatum record
  seller: PaymentKeyHash;
  buyer: PaymentKeyHash;
  hashlock: PaymentKeyHash;
  deadline: Integer;
end;
type HashlockAction = (Claim, Refund);
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Redeemer.Sha256(Datum.hashlock);
    require Context.Tx.SignedBy(Datum.buyer);
    accept
  end;
  Refund: begin
    require Context.Validity.StartsAfter(Datum.deadline);
    require Context.Tx.SignedBy(Datum.seller);
    accept
  end
  end
end.
|}

(* Locked flat whole-redeemer preimage: the explicit form of the cap-5
   leg. *)
let locked_whole_src =
  Printf.sprintf
    {|program ShaWholeOf;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  require(Sha256Of(ctx.TxInfo, ctx.Redeemer, '%s'));
  accept
end.|}
    "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

(* Older-route twin: the verbatim gen6-style flat general sha256 leg. *)
let twin_whole_src =
  {|program AnyLockOf;
params Context
begin
  require Context.Redeemer.Sha256("2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b");
  accept
end.
|}

(* Locked-only literal and const preimages against datum digests (the
   older surface has no explicit-preimage form). *)
let locked_lit_const_src const_hex =
  Printf.sprintf
    {|program ShaLitConst;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const pre: PaymentKeyHash = PaymentKeyHash('%s');
type D = record keeper: PaymentKeyHash; lock: Bytes; end;
var Spend: PlutusV3.SpendingScript; R: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as D;
  case ctx.Redeemer of
    constr 0:
      require(Sha256Of(ctx.TxInfo, 'open-sesame', R.lock));
      accept;
    constr 1:
      require(Sha256Of(ctx.TxInfo, pre, R.lock));
      accept;
  end;
end.|} const_hex

let small_datum lock =
  U.Constr (Z.zero, [ Ctx.bstr seller28; U.B lock ])

(* (label, redeemer, datum option [`Just htlc | `Nothing | `Wrong],
   signatories, lower, expected). *)
let claim_vectors =
  let just_htlc = `Just (htlc_datum hashlock) in
  [
    ("match", claim secret, just_htlc, [ buyer28 ], 0, Accept);
    ("wrong-preimage", claim (Bytes.of_string "guess"), just_htlc, [ buyer28 ], 0, Reject);
    ("empty-preimage", claim Bytes.empty, just_htlc, [ buyer28 ], 0, Reject);
    ( "digest-as-preimage",
      claim hashlock,
      just_htlc,
      [ buyer28 ],
      0,
      Reject );
    ("int-field", U.Constr (Z.zero, [ Ctx.int 7 ]), just_htlc, [ buyer28 ], 0, Reject);
    ("empty-constr", U.Constr (Z.zero, []), just_htlc, [ buyer28 ], 0, Reject);
    ("buyer-absent", claim secret, just_htlc, [ other28 ], 0, Reject);
    ("malformed-action", Ctx.bstr "not-a-constr", just_htlc, [ buyer28 ], 0, Reject);
    ("unknown-action", U.Constr (Z.of_int 7, []), just_htlc, [ buyer28 ], 0, Reject);
    ("missing-datum", claim secret, `Nothing, [ buyer28 ], 0, Reject);
    ("wrong-datum", claim secret, `Just (htlc_datum wrong_lock), [ buyer28 ], 0, Reject);
  ]

let refund_vectors =
  let just_htlc = `Just (htlc_datum hashlock) in
  [
    ("refund+", refund, just_htlc, [ seller28 ], deadline_ms + 1, Accept);
    ("refund-boundary", refund, just_htlc, [ seller28 ], deadline_ms, Reject);
    ("refund-early", refund, just_htlc, [ seller28 ], 0, Reject);
    ("refund-wrong-seller", refund, just_htlc, [ buyer28 ], deadline_ms + 1, Reject);
  ]

let datum_of = function
  | `Just d -> Ctx.just d
  | `Nothing -> Ctx.nothing

let vector_ctx (name, redeemer, datum, signatories, lower, _want) =
  ( name,
    arg_of_data
      (fc06_ctx ~redeemer ~signatories ~lower ~datum:(datum_of datum) ()),
    _want )

let whole_vectors =
  [
    ("secret", Ctx.bstr "secret", Accept);
    ("other", Ctx.bstr "other", Reject);
    ("empty", Ctx.bstr "", Reject);
    ("int", Ctx.int 0, Reject);
    ("constr", U.Constr (Z.zero, []), Reject);
    ("list", U.DataList [ Ctx.int 1 ], Reject);
  ]

let whole_ctx (name, redeemer, want) =
  let base = Ctx.spending_data ~signatories:[ buyer28 ] ~validity_lower:0 () in
  let sc =
    match base with
    | U.Constr (tag, [ txinfo; _; script_info ]) ->
        U.Constr (tag, [ txinfo; redeemer; script_info ])
    | _ -> assert_failure "fixture is not a ScriptContext"
  in
  (name, arg_of_data sc, want)

let lit_const_vectors =
  [
    ("lit-match", U.Constr (Z.zero, []), small_datum hashlock, Accept);
    ("lit-mismatch", U.Constr (Z.zero, []), small_datum const_lock, Reject);
    ("const-match", U.Constr (Z.one, []), small_datum const_lock, Accept);
    ("const-mismatch", U.Constr (Z.one, []), small_datum hashlock, Reject);
  ]

let lit_const_ctx (name, redeemer, datum, want) =
  let base = Ctx.spending_data ~signatories:[] ~validity_lower:0 () in
  let sc =
    match base with
    | U.Constr (tag, [ txinfo; _; script_info ]) ->
        U.Constr (tag, [ txinfo; redeemer; script_info ])
    | _ -> assert_failure "fixture is not a ScriptContext"
  in
  (name, arg_of_data (Ctx.with_spending_datum (Ctx.just datum) sc), want)

(* ------------------------------------------------------------------ *)
(* Cells.                                                             *)
(* ------------------------------------------------------------------ *)

let port_src () = read_file fc06_path

let run_vectors ~label uplc vectors =
  List.iter
    (fun (name, arg, want) ->
      assert_verdict (label ^ "/" ^ name) want (evaluate (label ^ "/" ^ name) uplc arg))
    vectors

(* Lane 88 r12 (BL-1/B2): envelope mutants off an accept shape, each
   pinned per artifact ((twin, locked) verdicts). The TxInfo stage the
   sha legs need rejects a mistagged or resized TxInfo on the checked
   twin exactly where the older route rejects it; the purpose/datum
   gates reject wrong-purpose and malformed ScriptInfo on both. A
   non-Constr shape faults at default and rejects named at -O1
   (verdict Reject either way). *)
let envelope_rows base =
  let txinfo_fields ctx =
    match ctx with
    | U.Constr (_, U.Constr (_, fields) :: _) -> fields
    | _ -> assert_failure "sha256of envelope: TxInfo not Constr"
  in
  let with_txinfo tx ctx =
    match ctx with
    | U.Constr (sc_tag, _ :: sc_rest) -> U.Constr (sc_tag, tx :: sc_rest)
    | _ -> assert_failure "sha256of envelope: ScriptContext not Constr"
  in
  let si_fields ctx =
    match ctx with
    | U.Constr (_, [ _; _; U.Constr (_, fields) ]) -> fields
    | _ -> assert_failure "sha256of envelope: ScriptInfo not Constr"
  in
  let with_si si ctx =
    match ctx with
    | U.Constr (sc_tag, [ tx; rd; _ ]) -> U.Constr (sc_tag, [ tx; rd; si ])
    | _ -> assert_failure "sha256of envelope: ScriptContext not Constr"
  in
  let drop_last fs =
    match List.rev fs with _ :: rest -> List.rev rest | [] -> []
  in
  let tfields = txinfo_fields base in
  let sfields = si_fields base in
  let tx tag fs =
    with_txinfo (U.Constr (Z.of_int tag, fs)) base
  in
  let si tag fs = with_si (U.Constr (Z.of_int tag, fs)) base in
  let policy28 = U.B (Bytes.make 28 'p') in
  let cred28 = U.Constr (Z.zero, [ U.B (Bytes.make 28 'q') ]) in
  [
    ("envelope-txinfo-tag1", tx 1 tfields);
    ("envelope-txinfo-arity15", tx 0 (drop_last tfields));
    ("envelope-txinfo-arity17", tx 0 (tfields @ [ U.I Z.zero ]));
    ("envelope-txinfo-int", with_txinfo (U.I (Z.of_int 7)) base);
    ("envelope-si-minting", si 0 [ policy28 ]);
    ("envelope-si-rewarding", si 2 [ cred28 ]);
    ("envelope-si-arity-plus1", si 1 (sfields @ [ U.I Z.zero ]));
    ("envelope-si-arity-minus1", si 1 (drop_last sfields));
    ("envelope-si-int", with_si (U.I (Z.of_int 7)) base);
  ]

let run_envelope ~label arts base =
  List.iter
    (fun (name, ctx) ->
      let arg = arg_of_data ctx in
      List.iter
        (fun (art_label, want, uplc) ->
          assert_verdict
            (label ^ "/" ^ art_label ^ "/" ^ name)
            want
            (evaluate (label ^ "/" ^ art_label ^ "/" ^ name) uplc arg))
        arts)
    (envelope_rows base)

let test_claim_agrees_at opt _ =
  (* Lane 88 r22: the verbatim older-route FC06 twin retires (located
     1:1 PASC-SURFACE-RETIRED, no artifact); the locked port keeps the
     whole claim battery against the expected table. *)
  assert_cli_retired ~label:("twin/claim/" ^ opt) ~opt twin_fc06_src;
  let locked = compile_cli ~label:"locked/claim" ~opt (port_src ()) in
  let vectors = List.map vector_ctx claim_vectors in
  run_vectors ~label:("locked/claim/" ^ opt) locked vectors;
  (* Lane 88 r12 (BL-1/B2): envelope rows on the claim accept shape. *)
  let claim_base =
    fc06_ctx ~redeemer:(claim secret) ~signatories:[ buyer28 ] ~lower:0
      ~datum:(datum_of (`Just (htlc_datum hashlock))) ()
  in
  run_envelope ~label:("claim/" ^ opt) [ ("locked", Reject, locked) ] claim_base

let test_claim_agrees ctxt = test_claim_agrees_at "" ctxt
let test_claim_agrees_o1 ctxt = test_claim_agrees_at "1" ctxt

let test_refund_agrees_at opt _ =
  (* Lane 88 r22: the verbatim older-route FC06 twin retires (located
     1:1 PASC-SURFACE-RETIRED, no artifact); the locked port keeps the
     whole refund battery against the expected table. *)
  assert_cli_retired ~label:("twin/refund/" ^ opt) ~opt twin_fc06_src;
  let locked = compile_cli ~label:"locked/refund" ~opt (port_src ()) in
  let vectors = List.map vector_ctx refund_vectors in
  run_vectors ~label:("locked/refund/" ^ opt) locked vectors;
  (* Lane 88 r12 (BL-1/B2): envelope rows on the refund accept shape. *)
  let refund_base =
    fc06_ctx ~redeemer:refund ~signatories:[ seller28 ]
      ~lower:(deadline_ms + 1)
      ~datum:(datum_of (`Just (htlc_datum hashlock))) ()
  in
  run_envelope ~label:("refund/" ^ opt) [ ("locked", Reject, locked) ] refund_base

let test_refund_agrees ctxt = test_refund_agrees_at "" ctxt
let test_refund_agrees_o1 ctxt = test_refund_agrees_at "1" ctxt

let test_whole_parity _ =
  (* Lane 88 r22: the verbatim older-route flat twin retires (located
     1:1 PASC-SURFACE-RETIRED, no artifact, at default and -O1); the
     locked explicit-preimage program keeps the whole whole-redeemer
     battery against the expected table. *)
  List.iter
    (fun opt ->
      assert_cli_retired ~label:"twin/whole" ~opt twin_whole_src;
      let locked = compile_cli ~label:"locked/whole" ~opt locked_whole_src in
      let vectors = List.map whole_ctx whole_vectors in
      run_vectors ~label:("locked/whole/" ^ opt) locked vectors;
      (* Lane 88 r12 (BL-1/B2): envelope rows on the whole accept shape. *)
      let whole_base =
        match Ctx.spending_data ~signatories:[ buyer28 ] ~validity_lower:0 () with
        | U.Constr (tag, [ txinfo; _; script_info ]) ->
            U.Constr (tag, [ txinfo; Ctx.bstr "secret"; script_info ])
        | _ -> assert_failure "whole envelope: fixture is not a ScriptContext"
      in
      run_envelope ~label:("whole/" ^ opt) [ ("locked", Reject, locked) ]
        whole_base)
    [ ""; "1" ]

let test_lit_const _ =
  let const_hex = encode_hex (Bytes.of_string const28) in
  List.iter
    (fun opt ->
      let uplc =
        compile_cli ~label:"locked/lit-const" ~opt (locked_lit_const_src const_hex)
      in
      run_vectors ~label:("locked/lit-const/" ^ opt) uplc
        (List.map lit_const_ctx lit_const_vectors))
    [ ""; "1" ]

let secret_hex =
  "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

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

let neg_int_field_shell =
  Printf.sprintf
    {|program ShaNegInt;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type D = record n: Integer; end;
var Spend: PlutusV3.SpendingScript; R: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as D;
  require(Sha256Of(ctx.TxInfo, R.n, '%s'));
  accept
end.|} secret_hex

let test_refusals_operand _ =
  assert_cli_refuses ~label:"int-preimage" ~code:"PASC-EP-E008"
    (neg_shell (Printf.sprintf "Sha256Of(ctx.TxInfo, 7, '%s')" secret_hex));
  assert_cli_refuses ~label:"int-field-preimage" ~code:"PASC-EP-E008" neg_int_field_shell;
  assert_cli_refuses ~label:"bad-hex-digest" ~code:"PASC-EP-E008"
    (neg_shell "Sha256Of(ctx.TxInfo, 'secret', 'zzzz')");
  assert_cli_refuses ~label:"redeemer-as-digest" ~code:"PASC-EP-E008"
    (neg_shell "Sha256Of(ctx.TxInfo, 'secret', ctx.Redeemer)")

(* + connective matrix (B1): [or]/[not]/[if] over the sha256of leg
   run the [fail] continuation on a preimage mismatch — default and
   -O1, pinned pluc. The literal preimage 'open-sesame' hashes to the
   htlc lock; a different literal mismatches. *)
(* Lane 88 r13 (ADDENDUM 8(1), audit): the or/if shapes carry the
   Spending cast for their SignedBy arm (the not-shape is Sha256Of
   only and stays meaningful under the same cast). *)
let sha256of_conn_src stmt =
  Printf.sprintf
    {|program ShaOfConn;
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
  %s
  accept
end.|}
    (encode_hex (Bytes.of_string seller28))
    stmt

let test_sha256of_connectives _ =
  let lock_hex = encode_hex hashlock in
  let wrong_hex =
    encode_hex (Cabol_common.Sha256.sha256_bytes (Bytes.of_string "wrong"))
  in
  let stmt_of = Printf.sprintf "Sha256Of(ctx.TxInfo, 'open-sesame', '%s')" in
  let or_src digest =
    sha256of_conn_src
      (Printf.sprintf "require(%s or SignedBy(ctx.TxInfo, ben));"
         (stmt_of digest))
  in
  let not_src digest =
    sha256of_conn_src (Printf.sprintf "require(not %s);" (stmt_of digest))
  in
  let if_src digest =
    sha256of_conn_src
      (Printf.sprintf
         "if %s then accept else require(SignedBy(ctx.TxInfo, ben));"
         (stmt_of digest))
  in
  let run label uplc' signers want =
    (* The datum is never read by these programs; the digest under test
       is the compiled literal. The Spending cast validates the
       DatumOption shape, so the helper's bare datum is Just-wrapped
       here (r13 ADDENDUM 8(1); the claim/refund helpers keep their
       bare-datum shape for the datum-reading ports). *)
    let arg =
      arg_of_data
        (fc06_ctx ~redeemer:refund ~signatories:signers ~lower:0
           ~datum:(Ctx.just (htlc_datum hashlock)) ())
    in
    assert_verdict label want (evaluate label uplc' arg)
  in
  let check opt =
    let tag = if opt = "" then "" else "-O1" in
    let o = compile_cli ~label:("or" ^ tag) ~opt (or_src lock_hex) in
    let ow = compile_cli ~label:("or-wrong" ^ tag) ~opt (or_src wrong_hex) in
    let n = compile_cli ~label:("not" ^ tag) ~opt (not_src lock_hex) in
    let nw = compile_cli ~label:("not-wrong" ^ tag) ~opt (not_src wrong_hex) in
    let i = compile_cli ~label:("if" ^ tag) ~opt (if_src lock_hex) in
    let iw = compile_cli ~label:("if-wrong" ^ tag) ~opt (if_src wrong_hex) in
    (* [or]: either true disjunct accepts. *)
    run ("or" ^ tag ^ "/match-accepts") o [] Accept;
    run ("or-wrong" ^ tag ^ "/mismatch+signed-accepts") ow [ seller28 ]
      Accept;
    run ("or-wrong" ^ tag ^ "/mismatch+unsigned-rejects") ow [] Reject;
    (* [not]: mismatch accepts, match rejects. *)
    run ("not" ^ tag ^ "/match-rejects") n [] Reject;
    run ("not-wrong" ^ tag ^ "/mismatch-accepts") nw [] Accept;
    (* [if]: match runs the then branch, mismatch falls to the else. *)
    run ("if" ^ tag ^ "/match-accepts") i [] Accept;
    run ("if-wrong" ^ tag ^ "/mismatch+signed-accepts") iw [ seller28 ]
      Accept;
    run ("if-wrong" ^ tag ^ "/mismatch+unsigned-rejects") iw [] Reject
  in
  check "";
  check "1"

let test_refusals_arity _ =
  assert_cli_refuses ~label:"arity-2" ~code:"PASC-EP-E008"
    (neg_shell "Sha256Of(ctx.TxInfo, 'secret')");
  assert_cli_refuses ~label:"arity-4" ~code:"PASC-EP-E008"
    (neg_shell
       (Printf.sprintf "Sha256Of(ctx.TxInfo, 'secret', '%s', 'secret')" secret_hex));
  assert_cli_refuses ~label:"non-tx-first" ~code:"PASC-EP-E008"
    (neg_shell
       (Printf.sprintf "Sha256Of(ctx.Redeemer, 'secret', '%s')" secret_hex))

let suite =
  "ep-sha256of"
  >::: [
         "claim rows hold on the locked port, twin retired"
         >:: test_claim_agrees;
         "claim rows hold on the locked port, twin retired at -O1"
         >:: test_claim_agrees_o1;
         "refund rows hold on the locked port, twin retired"
         >:: test_refund_agrees;
         "refund rows hold on the locked port, twin retired at -O1"
         >:: test_refund_agrees_o1;
         "whole-redeemer preimage holds on locked, flat twin retired"
         >:: test_whole_parity;
         "literal and const preimages hash against datum digests"
         >:: test_lit_const;
         "operand refusals (E008)" >:: test_refusals_operand;
         "arity and first-operand refusals (E008)" >:: test_refusals_arity;
         "or/not/if over the sha256of leg (B1)"
         >:: test_sha256of_connectives;
       ]

let () = run_test_tt_main suite
