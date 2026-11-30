(* EP-PASCARD capability 11a — raw Bytes datum fields on the locked
   surface (FAM-1 item 4: the FC06 32-byte datum hashlock).

   A `Bytes`-typed datum field reads as raw bytes (no 28-byte gate —
   the older route's Datum_bytes element): usable everywhere bytes
   operands are accepted (`=` comparisons, Sha256 digests including
   32-byte digests, output-datum casts). Nominal 28-byte positions
   (SignedBy keys, ValuePaid beneficiaries) admit raw fields and fail
   closed on non-28-byte values by mismatch (the signatories walk
   itself gates 28-byte hashes, so malformed-ledger fixtures reject
   on both routes; the battery uses ledger-accurate fixtures).

   A 32-byte raw datum digest makes the whole-redeemer Sha256 leg
   live (the preimage is the whole raw-bytes redeemer). The twin
   story (Lane 88 r22): every older-route twin retires at the
   product route with the single located 1:1 PASC-SURFACE-RETIRED
   refusal (no artifact, at default and -O1); the locked side keeps
   the whole battery against the expected table. The older route's
   datum-digest refusal (PASC-P5-E022, cap-5 precedent) is retired
   with the route. Output-cast Bytes fields keep the expected table
   on the locked route; the older positional BytesField twin is
   retired (both raw).

   No tracked program enrolls here (the FC06 Claim needs the field
   preimage slot too — capability 11b).

   Tests (cells, all through the pinned pluc under direnv):
   + raw_digest[_o1] — 32-byte raw digest with whole-redeemer
     preimage: match/mismatch/28-byte/truncated-field (default, -O1).
   + raw_eq[_o1] — raw field equality against a literal (default, -O1).
   + output_raw_agrees[_o1] — output-cast Bytes field keeps the
     expected table on the locked route; the older positional twin
     retires (located 1:1 PASC-SURFACE-RETIRED, no artifact)
     (default, -O1).
   + datum_digest_twin_refuses — the older datum-digest twin
     retires (located 1:1 PASC-SURFACE-RETIRED, no artifact, at
     default and -O1).
   − no new checker refusals: raw fields admit everywhere bytes do
     (fail-closed at evaluation).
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
  let src_path = Filename.temp_file "ep_rawbytes_src" ".pascard" in
  let uplc_path = Filename.temp_file "ep_rawbytes_uplc" ".uplc" in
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
  let src_path = Filename.temp_file "ep_rawbytes_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_rawbytes_neg" ".out" in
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
  let src_path = Filename.temp_file "ep_rawbytes_ret" ".pascard" in
  let uplc_path = src_path ^ ".uplc" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove src_path with Sys_error _ -> ());
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove (uplc_path ^ ".map") with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_rawbytes_ret" ".out" in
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
  assert_bool "pluc is required for raw-bytes cells"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ep-rawbytes-pluc" ".stdout" in
  let err_path = Filename.temp_file "ep-rawbytes-pluc" ".stderr" in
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
  let uplc_path = Filename.temp_file "ep-rawbytes-uplc" ".uplc" in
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

(* Locked raw-digest gate: the 32-byte datum hashlock with the whole
   raw-bytes redeemer as preimage. *)
let locked_raw_sha_src =
  {|program Cap11RawSha;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    hashlock: Bytes;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as D;
  require(Sha256(ctx.TxInfo, R.hashlock));
  accept
end.|}

(* Locked raw equality: the raw field against a 32-byte literal. *)
let locked_raw_eq_src raw_lit =
  Printf.sprintf
    {|program Cap11RawEq;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    h: Bytes;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as D;
  require(R.h = '%s');
  accept
end.|} raw_lit

(* Locked output-cast raw field as signer (the ladder shape). *)
let locked_output_raw_src =
  {|program Cap11OutputRaw;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  C = record
    h: Bytes;
  end;
var
  Spend: PlutusV3.SpendingScript;
  Cont: C;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Cont :=
    OutputDatum(ctx.TxInfo, 0) as C;
  require(SignedBy(ctx.TxInfo, Cont.h));
  accept
end.|}

(* Older-route datum-digest shape (Lane 88 r22: retired — located 1:1
   PASC-SURFACE-RETIRED, no artifact). *)
let twin_datum_digest_src =
  {|program DatumDigestTwin;
params Context
purpose spending;
type D record
  hashlock: PaymentKeyHash;
end;
begin
  require Context.Redeemer.Sha256(Datum.hashlock);
  accept
end.
|}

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

(* Replace the spending datum wholesale. *)
let set_datum (d : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (sc_tag, txinfo :: redeemer :: si :: sc_rest) -> (
      match si with
      | U.Constr (si_tag, outref :: _) ->
          let si =
            U.Constr (si_tag, [ outref; U.Constr (Z.zero, [ d ]) ])
          in
          U.Constr (sc_tag, txinfo :: redeemer :: si :: sc_rest)
      | _ -> assert_failure "scriptinfo is not a Constr")
  | _ -> assert_failure "context is not Constr [txinfo; redeemer; si]"

(* Replace the redeemer wholesale. *)
let with_redeemer redeemer ctx =
  match ctx with
  | U.Constr (sc_tag, [ txinfo; _; si ]) ->
      U.Constr (sc_tag, [ txinfo; redeemer; si ])
  | _ -> assert_failure "context is not Constr [txinfo; redeemer; si]"

(* Replace TxInfo field 2 (outputs) item [idx]'s datum (field 2) with
   [datum_value] wholesale. *)
let set_output_datum idx datum_value ctx =
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) -> (
          let rec replace_at n value = function
            | [] -> None
            | _ :: rest when n = 0 -> Some (value :: rest)
            | head :: rest -> (
                match replace_at (n - 1) value rest with
                | None -> None
                | Some r -> Some (head :: r))
          in
          match List.nth_opt fields 2 with
          | Some (U.DataList outs) -> (
              match List.nth_opt outs idx with
              | Some (U.Constr (txout_tag, txout_fields)) -> (
                  match replace_at 2 datum_value txout_fields with
                  | None -> assert_failure "TxOut has no datum field"
                  | Some txout_fields ->
                      let outs =
                        List.mapi
                          (fun i out ->
                            if i = idx then U.Constr (txout_tag, txout_fields)
                            else out)
                          outs
                      in
                      let fields =
                        match replace_at 2 (U.DataList outs) fields with
                        | None -> assert_failure "TxInfo has no outputs field"
                        | Some fields -> fields
                      in
                      U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest))
              | _ -> assert_failure "output is not a Constr TxOut")
          | _ -> assert_failure "TxInfo.outputs is not a DataList")
      | _ -> assert_failure "txinfo is not a Constr")
  | _ -> assert_failure "context is not a Constr"

let raw_base =
  Fx.to_script_context_data ~signatories:[]
    (Fx.Spending
       {
         Fx.tx_id = "cap11-raw";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = "ben";
       })

(* Test vector (computed off-band via python hashlib): preimage =
   bytes 0x01..0x20, digest = sha256(preimage). The whole-redeemer
   preimage path hashes raw bytes, so any 32-byte preimage works. *)
let vector_preimage = "0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f20"
let vector_digest = "ae216c2ef5247a3782c135efa279a3e4cdc61094270f5d2be58c6204b7a612c9"

let hex_bytes hex =
  let n = String.length hex / 2 in
  Bytes.init n (fun i -> Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2)))

(* + the 32-byte raw digest makes the whole-redeemer leg live. *)
let run_raw_digest ~label ~opt =
  let locked =
    compile_cli ~label:("locked raw digest " ^ label) ~opt locked_raw_sha_src
  in
  let digest = hex_bytes vector_digest in
  let preimage = hex_bytes vector_preimage in
  List.iter
    (fun (name, hashlock, pre, want) ->
      let arg =
        arg_of_data
          (raw_base |> set_datum (U.Constr (Z.zero, [ U.B hashlock ]))
          |> with_redeemer (U.B pre))
      in
      assert_verdict ("locked-raw-digest/" ^ name) want
        (evaluate ("locked-raw-digest/" ^ name) locked arg))
    [
      ("match-accepts", digest, preimage, Accept);
      ("wrong-preimage-rejects", digest, Bytes.of_string "nope", Reject);
      ( "28-byte-digest-rejects",
        Bytes.of_string (String.make 28 'd'),
        preimage,
        Reject );
      ( "truncated-field-rejects",
        Bytes.sub digest 0 16,
        preimage,
        Reject );
      ( "non-bytes-field-rejects",
        Bytes.of_string "",
        preimage,
        Reject );
    ]

let test_raw_digest _ = run_raw_digest ~label:"default" ~opt:""

let test_raw_digest_o1 _ = run_raw_digest ~label:"-O1" ~opt:"1"

(* + raw field equality against a 32-byte literal. *)
let run_raw_eq ~label ~opt =
  let lit = String.make 32 'a' in
  let locked =
    compile_cli ~label:("locked raw eq " ^ label) ~opt (locked_raw_eq_src lit)
  in
  List.iter
    (fun (name, h, want) ->
      let arg =
        arg_of_data
          (raw_base |> set_datum (U.Constr (Z.zero, [ U.B h ]))
          |> with_redeemer (U.B (Bytes.of_string "r")))
      in
      assert_verdict ("locked-raw-eq/" ^ name) want
        (evaluate ("locked-raw-eq/" ^ name) locked arg))
    [
      ("match-accepts", Bytes.of_string lit, Accept);
      ("mismatch-rejects", Bytes.of_string (String.make 32 'b'), Reject);
    ]

let test_raw_eq _ = run_raw_eq ~label:"default" ~opt:""

let test_raw_eq_o1 _ = run_raw_eq ~label:"-O1" ~opt:"1"

(* Older-route positional twin for the output-cast raw field (the
   ladder shape). Lane 88 r22: retires (located 1:1
   PASC-SURFACE-RETIRED, no artifact). *)
let twin_output_raw_src =
  {|program OutputRawTwin;
params Context
purpose spending
begin
  require Context.Tx.SignedBy(Context.Tx.OutputDatum(0).BytesField(0));
  accept
end.
|}

(* + the output-cast raw field keeps the expected table on the locked
   route (raw; the ladder shape), and the older positional twin
   retires. *)
let run_output_raw_agrees ~label ~opt =
  (* Lane 88 r22: the older positional twin retires (located 1:1
     PASC-SURFACE-RETIRED, no artifact); the locked side keeps the
     whole battery against the expected table. *)
  assert_cli_retired ~label:("older output raw twin " ^ label) ~opt
    twin_output_raw_src;
  let locked =
    compile_cli ~label:("locked output raw " ^ label) ~opt locked_output_raw_src
  in
  let h28 = Bytes.of_string (String.make 28 'h') in
  let z28 = Bytes.to_string (Bytes.of_string (String.make 28 'z')) in
  let go datum_value signatories =
    let base =
      Fx.to_script_context_data ~signatories
        (Fx.Spending
           {
             Fx.tx_id = "cap11-output";
             out_index = 0;
             redeemer_int = 0;
             deadline_posix_ms = 0;
             lovelace_have = 100;
             lovelace_need = 0;
             datum_beneficiary = "ben";
           })
    in
    arg_of_data
      (base |> set_output_datum 0 datum_value
      |> with_redeemer (U.Constr (Z.zero, [])))
  in
  List.iter
    (fun (name, datum_value, signatories, want) ->
      let arg = go datum_value signatories in
      assert_verdict ("locked-output-raw/" ^ name) want
        (evaluate ("locked-output-raw/" ^ name) locked arg))
    [
      ( "match-accepts",
        U.Constr (Z.of_int 2, [ U.Constr (Z.zero, [ U.B h28 ]) ]),
        [ Bytes.to_string h28 ],
        Accept );
      ( "mismatch-rejects",
        U.Constr (Z.of_int 2, [ U.Constr (Z.zero, [ U.B h28 ]) ]),
        [ z28 ],
        Reject );
      ("missing-rejects", U.Constr (Z.zero, []), [ Bytes.to_string h28 ], Reject);
    ]

let test_output_raw_agrees _ = run_output_raw_agrees ~label:"default" ~opt:""

let test_output_raw_agrees_o1 _ = run_output_raw_agrees ~label:"-O1" ~opt:"1"

(* + the older datum-digest twin retires: the E022 refusal is gone
   with the route (Lane 88 r22: located 1:1 PASC-SURFACE-RETIRED,
   no artifact, at default and -O1). *)
let test_datum_digest_twin_refuses _ =
  assert_cli_retired ~label:"older datum digest/default" ~opt:""
    twin_datum_digest_src;
  assert_cli_retired ~label:"older datum digest/-O1" ~opt:"1"
    twin_datum_digest_src

(* + a raw field in an int slot stays E008. *)
let test_raw_int_slot_refuses _ =
  assert_cli_refuses ~label:"raw field in int slot" ~code:"PASC-EP-E008"
    {|program RawNegInt;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    h: Bytes;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as D;
  require(StartsAfter(ctx.TxInfo.Validity, R.h));
  accept
end.|}

let suite =
  "ep-rawbytes"
  >::: [
         "raw digest makes the leg live" >:: test_raw_digest;
         "raw digest makes the leg live at -O1" >:: test_raw_digest_o1;
         "raw equality against a literal" >:: test_raw_eq;
         "raw equality against a literal at -O1" >:: test_raw_eq_o1;
         "output-cast raw holds on locked, older twin retired"
         >:: test_output_raw_agrees;
         "output-cast raw holds on locked, older twin retired at -O1"
         >:: test_output_raw_agrees_o1;
         "older datum-digest twin retired (PASC-SURFACE-RETIRED)"
         >:: test_datum_digest_twin_refuses;
         "raw field in int slot refused (E008)" >:: test_raw_int_slot_refuses;
       ]

let () = run_test_tt_main suite
