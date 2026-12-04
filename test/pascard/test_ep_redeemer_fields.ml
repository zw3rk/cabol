(* EP-PASCARD capability 10 — redeemer-field reads on the locked
   surface (FAM-1 item 4: the FC06 Claim preimage rides redeemer
   field 0).

   A case arm binds its constructor fields positionally:

     case ctx.Redeemer of
       constr 0 (preimage: Bytes):
         ...

   The binding count is the arm's exact arity (like the older R-P
   route's inferred max-index-plus-one with its exact-list gate): a
   field-less arm keeps the bare-action ABI (arity 0, the
   capability-1 empty-list gate byte for byte). Each bound field is
   Bytes (raw bytes, no length gate — the older R-P Datum_bytes
   element) or Integer; anything else, duplicate fields, and fields
   shadowing an outer binding are refused. Each read walks the
   redeemer constructor from the context per use and fails closed on
   a non-Constr redeemer or a wrongly-typed payload (UnBData/UnIData
   faults); reads are in-range by construction (the gate pins the
   arity). Bound fields are usable everywhere the matching bytes/int
   operands are accepted (SignedBy, StartsAfter, ValuePaid,
   comparisons); the Sha256 digest stays closed (a field digest
   needs a field preimage — capability 11).

   Twins: the older R-P programs with BytesField/IntField operands
   (test_rp_redeemer_fields.ml shapes) retire under lane 88 r22
   (located 1:1 PASC-SURFACE-RETIRED, no artifact, at default and
   -O1); the locked cells keep the expected table. Extra/short
   constructors reject on the locked route (the older exact-list gate).
   A field used in the wrong-typed slot is a compile refusal on locked
   (the binding type drives operand admission, like the older
   accessor). Field legs are compositional under connectives (unlike
   the terminal value/mint/sha256 legs) — pinned locked-only.

   No tracked program enrolls yet: FC06's Claim also needs the
   field preimage slot (capability 11) and a 32-byte datum hashlock.

   Tests (cells, all through the pinned pluc under direnv):
   + pay_agrees[_o1] — BytesField signer keeps the expected table on
     the locked route; the older R-P twin is retired (default, -O1).
   + after_agrees[_o1] — IntField deadline keeps the expected table
     on the locked route; the older twin is retired (default, -O1).
   + value_agrees[_o1] — field/field value leg keeps the expected
     table on the locked route; the older twin is retired
     (default, -O1).
   + or_composes — a mismatching or-left field leg runs the right
     branch (locked-only).
   − refusals — bad field types, duplicates, shadowing, cross-arm
     use, and mistyped slots stay E007/E008 on locked.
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
  let src_path = Filename.temp_file "ep_rdfield_src" ".pascard" in
  let uplc_path = Filename.temp_file "ep_rdfield_uplc" ".uplc" in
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
  let src_path = Filename.temp_file "ep_rdfield_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_rdfield_neg" ".out" in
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
   empty stdout, no artifact, and the single located 1:1
   [PASC-SURFACE-RETIRED] naming the locked form. *)
let assert_cli_retired ~label ~opt src =
  let src_path = Filename.temp_file "ep_rdfield_ret" ".pascard" in
  let uplc_path = src_path ^ ".uplc" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove src_path with Sys_error _ -> ());
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove (uplc_path ^ ".map") with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_rdfield_ret" ".out" in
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

let run_pluc uplc_path arg =
  assert_bool "pluc is required for redeemer-field cells"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ep-rdfield-pluc" ".stdout" in
  let err_path = Filename.temp_file "ep-rdfield-pluc" ".stderr" in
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
  let uplc_path = Filename.temp_file "ep-rdfield-uplc" ".uplc" in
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

(* Locked BytesField signer: arm 0 binds field 0, arm 1 is bare. *)
let locked_pay_src =
  {|program Cap10Fields;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (s: Bytes):
      require(SignedBy(ctx.TxInfo, s));
      accept;
    constr 1:
      accept;
  end;
end.|}

(* Older-route twin: the R-P BytesField signer (Go/Stop tags 0/1). *)
let twin_pay_src =
  {|program RedeemerVault;
params Context
purpose spending;
type Act = (Go, Stop);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.SignedBy(Context.Redeemer.BytesField(0));
    accept
  end;
  Stop: begin
    accept
  end
  end
end.
|}

(* Locked IntField deadline. *)
let locked_after_src =
  {|program Cap10After;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 2 (n: Integer):
      require(StartsAfter(ctx.TxInfo.Validity, n));
      accept;
    constr 1:
      accept;
  end;
end.|}

(* Older-route twin: the R-P IntField deadline. *)
let twin_after_src =
  {|program AfterGate;
params Context
purpose spending;
type Act = (No, Yes, Go);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Validity.StartsAfter(Context.Redeemer.IntField(0));
    accept
  end;
  No: begin
    accept
  end;
  Yes: begin
    accept
  end
  end
end.
|}

(* Locked field/field value leg. *)
let locked_value_src =
  {|program Cap10Value;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 3 (b: Bytes, m: Integer):
      require(ValuePaidToAtLeast(ctx.TxInfo, b, m));
      accept;
    constr 1:
      accept;
  end;
end.|}

(* Older-route twin: the uniform field/field value leg. *)
let twin_value_src =
  {|program FieldValue;
params Context
purpose spending;
type Act = (No, Yes, Go, Pay);
begin
  case Context.Redeemer of
  Pay: begin
    require Context.Tx.ValuePaidToAtLeast(Context.Redeemer.BytesField(0), Context.Redeemer.IntField(1));
    accept
  end;
  No: begin
    accept
  end;
  Yes: begin
    accept
  end;
  Go: begin
    accept
  end
  end
end.
|}

let neg_shell check_body =
  Printf.sprintf
    {|program FieldNeg;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (s: Bytes):
%s
      accept;
    constr 1:
      accept;
  end;
end.|} check_body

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

(* Replace the redeemer wholesale. *)
let with_redeemer redeemer ctx =
  match ctx with
  | U.Constr (sc_tag, [ txinfo; _; si ]) ->
      U.Constr (sc_tag, [ txinfo; redeemer; si ])
  | _ -> assert_failure "context is not Constr [txinfo; redeemer; si]"

let s28 = String.make 28 's'
let x28 = String.make 28 'x'

let pay_base ~signatories =
  Fx.to_script_context_data ~signatories
    (Fx.Spending
       {
         Fx.tx_id = "cap10-pay";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 100;
         lovelace_need = 0;
         datum_beneficiary = "ben";
       })

(* + the BytesField signer keeps the expected table on the locked
   route. Lane 88 r22: the older R-P twin retires (located 1:1
   PASC-SURFACE-RETIRED, no artifact) at the covered opt. *)
let run_pay_agrees ~label ~opt =
  assert_cli_retired ~label:("twin pay " ^ label) ~opt twin_pay_src;
  let locked = compile_cli ~label:("locked pay " ^ label) ~opt locked_pay_src in
  let constr0 field = U.Constr (Z.zero, [ field ]) in
  List.iter
    (fun (name, redeemer, signatories, want) ->
      let arg = arg_of_data (pay_base ~signatories |> with_redeemer redeemer) in
      assert_verdict ("locked-pay/" ^ name) want
        (evaluate ("locked-pay/" ^ name) locked arg))
    [
      ("match-accepts", constr0 (U.B (Bytes.of_string s28)), [ s28 ], Accept);
      ("mismatch-rejects", constr0 (U.B (Bytes.of_string x28)), [ s28 ], Reject);
      ("empty-ctor-rejects", U.Constr (Z.zero, []), [ s28 ], Reject);
      ( "long-ctor-rejects",
        U.Constr
          (Z.zero, [ U.B (Bytes.of_string s28); U.B (Bytes.of_string x28) ]),
        [ s28 ],
        Reject );
      ("unknown-tag-rejects", U.Constr (Z.of_int 5, []), [ s28 ], Reject);
      ("non-constr-rejects", U.B (Bytes.of_string s28), [ s28 ], Reject);
      ( "int-payload-rejects",
        constr0 (U.I Z.zero),
        [ s28 ],
        Reject );
      ("stop-bare-accepts", U.Constr (Z.one, []), [], Accept);
    ]

let test_pay_agrees _ = run_pay_agrees ~label:"default" ~opt:""

let test_pay_agrees_o1 _ = run_pay_agrees ~label:"-O1" ~opt:"1"

(* REAL Plutus V3 interval with a controlled finite lower bound (see
   test_ep_starts_after.ml). *)
let test_interval ~lower ~closed =
  let finite_ext t = U.Constr (Z.one, [ U.I (Z.of_int t) ]) in
  let closure c = U.Constr (Z.of_int (if c then 1 else 0), []) in
  let bound ext cl = U.Constr (Z.zero, [ ext; cl ]) in
  let upper = bound (finite_ext (lower + 1_000_000)) (closure false) in
  U.Constr (Z.zero, [ bound (finite_ext lower) (closure closed); upper ])

(* Replace TxInfo field 7 (valid range) wholesale. *)
let set_valid_range (iv : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) -> (
          let rec replace_at index value = function
            | [] -> None
            | _ :: rest when index = 0 -> Some (value :: rest)
            | head :: rest -> (
                match replace_at (index - 1) value rest with
                | None -> None
                | Some rest -> Some (head :: rest))
          in
          match replace_at 7 iv fields with
          | None -> assert_failure "TxInfo has no field 7"
          | Some fields ->
              U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest))
      | _ -> assert_failure "txinfo is not a Constr")
  | _ -> assert_failure "context is not a Constr"

(* + the IntField deadline keeps the expected table on the locked
   route. Lane 88 r22: the older R-P twin retires (located 1:1
   PASC-SURFACE-RETIRED, no artifact) at the covered opt. *)
let run_after_agrees ~label ~opt =
  assert_cli_retired ~label:("twin after " ^ label) ~opt twin_after_src;
  let locked =
    compile_cli ~label:("locked after " ^ label) ~opt locked_after_src
  in
  let go field range =
    with_redeemer (U.Constr (Z.of_int 2, [ field ]))
      (set_valid_range range (pay_base ~signatories:[]))
  in
  List.iter
    (fun (name, field, range, want) ->
      let arg = arg_of_data (go field range) in
      assert_verdict ("locked-after/" ^ name) want
        (evaluate ("locked-after/" ^ name) locked arg))
    [
      ( "above-accepts",
        U.I (Z.of_int 1000),
        test_interval ~lower:1001 ~closed:true,
        Accept );
      ( "at-rejects",
        U.I (Z.of_int 1000),
        test_interval ~lower:1000 ~closed:true,
        Reject );
      ( "bytes-payload-rejects",
        U.B (Bytes.of_string s28),
        test_interval ~lower:1001 ~closed:true,
        Reject );
    ]

let test_after_agrees _ = run_after_agrees ~label:"default" ~opt:""

let test_after_agrees_o1 _ = run_after_agrees ~label:"-O1" ~opt:"1"

(* + the field/field value leg keeps the expected table on the
   locked route. Lane 88 r22: the older uniform twin retires
   (located 1:1 PASC-SURFACE-RETIRED, no artifact) at the covered
   opt. *)
let run_value_agrees ~label ~opt =
  assert_cli_retired ~label:("twin value " ^ label) ~opt twin_value_src;
  let locked =
    compile_cli ~label:("locked value " ^ label) ~opt locked_value_src
  in
  let go beneficiary minimum paid =
    let base =
      Fx.to_script_context_data ~signatories:[] ~output_addrs:[ (beneficiary, paid) ]
        (Fx.Spending
           {
             Fx.tx_id = "cap10-value";
             out_index = 0;
             redeemer_int = 0;
             deadline_posix_ms = 0;
             lovelace_have = paid;
             lovelace_need = 0;
             datum_beneficiary = "ben";
           })
    in
    with_redeemer
      (U.Constr
         (Z.of_int 3, [ U.B (Bytes.of_string beneficiary); U.I (Z.of_int minimum) ]))
      base
  in
  List.iter
    (fun (name, beneficiary, minimum, paid, want) ->
      let arg = arg_of_data (go beneficiary minimum paid) in
      assert_verdict ("locked-value/" ^ name) want
        (evaluate ("locked-value/" ^ name) locked arg))
    [
      ("exact-accepts", s28, 40, 40, Accept);
      ("over-accepts", s28, 40, 100, Accept);
      ("under-rejects", s28, 40, 39, Reject);
    ]

let test_value_agrees _ = run_value_agrees ~label:"default" ~opt:""

let test_value_agrees_o1 _ = run_value_agrees ~label:"-O1" ~opt:"1"

(* + a mismatching or-left field leg runs the right branch
   (compositional, locked-only — the older routes have no
   connectives). *)
let test_or_composes _ =
  let src =
    {|program Cap10Or;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (s: Bytes):
      require(SignedBy(ctx.TxInfo, s) or SignedBy(ctx.TxInfo, s));
      accept;
    constr 1:
      accept;
  end;
end.|}
  in
  let uplc = compile_cli ~label:"locked or-composes" ~opt:"" src in
  (* Left mismatches, right matches the field: the right branch runs
     (compositional) and accepts. *)
  let arg_accept =
    arg_of_data
      (pay_base ~signatories:[ x28 ]
      |> with_redeemer (U.Constr (Z.zero, [ U.B (Bytes.of_string x28) ])))
  in
  assert_verdict "locked-or/right-matches" Accept
    (evaluate "locked-or/right-matches" uplc arg_accept);
  (* Both sides mismatch: rejects. *)
  let arg_reject =
    arg_of_data
      (pay_base ~signatories:[ s28 ]
      |> with_redeemer (U.Constr (Z.zero, [ U.B (Bytes.of_string x28) ])))
  in
  assert_verdict "locked-or/both-mismatch" Reject
    (evaluate "locked-or/both-mismatch" uplc arg_reject)

(* − located checker refusals, no artifact: bad field types,
   duplicates, shadowing, cross-arm use, and mistyped slots stay
   E007/E008. *)
let test_refusals _ =
  assert_cli_refuses ~label:"data field type" ~code:"PASC-EP-E008"
    {|program FieldNegType;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (s: Data):
      require(SignedBy(ctx.TxInfo, s));
      accept;
    constr 1:
      accept;
  end;
end.|};
  assert_cli_refuses ~label:"pkh field type" ~code:"PASC-EP-E008"
    {|program FieldNegPkh;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (s: PaymentKeyHash):
      require(SignedBy(ctx.TxInfo, s));
      accept;
    constr 1:
      accept;
  end;
end.|};
  assert_cli_refuses ~label:"duplicate fields" ~code:"PASC-EP-E008"
    {|program FieldNegDup;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (s: Bytes, s: Integer):
      require(SignedBy(ctx.TxInfo, s));
      accept;
    constr 1:
      accept;
  end;
end.|};
  assert_cli_refuses ~label:"field shadows var" ~code:"PASC-EP-E007"
    {|program FieldNegShadow;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (Spend: Bytes):
      require(SignedBy(ctx.TxInfo, Spend));
      accept;
    constr 1:
      accept;
  end;
end.|};
  assert_cli_refuses ~label:"field used outside its arm" ~code:"PASC-EP-E008"
    {|program FieldNegScope;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0 (s: Bytes):
      require(SignedBy(ctx.TxInfo, s));
      accept;
    constr 1:
      require(SignedBy(ctx.TxInfo, s));
      accept;
  end;
end.|};
  assert_cli_refuses ~label:"bytes field in int slot" ~code:"PASC-EP-E008"
    (neg_shell "      require(StartsAfter(ctx.TxInfo.Validity, s));")

let suite =
  "ep-redeemer-fields"
  >::: [
         "BytesField signer: twin retired, locked table holds"
         >:: test_pay_agrees;
         "BytesField signer at -O1: twin retired, locked table holds"
         >:: test_pay_agrees_o1;
         "IntField deadline: twin retired, locked table holds"
         >:: test_after_agrees;
         "IntField deadline at -O1: twin retired, locked table holds"
         >:: test_after_agrees_o1;
         "field/field value: twin retired, locked table holds"
         >:: test_value_agrees;
         "field/field value at -O1: twin retired, locked table holds"
         >:: test_value_agrees_o1;
         "or-left field mismatch runs right" >:: test_or_composes;
         "checker refusals (E007/E008 locked)" >:: test_refusals;
       ]

let () = run_test_tt_main suite
