(* EP-PASCARD capability 8 — OutputDatum continuation reads on the
   locked surface (FAM-1 parity row 8; the 30 output_datum_reads pins).

   A typed output cast opens one continuation output's inline datum:

     Cont :=
       OutputDatum(ctx.TxInfo, <output>) as C;

   [C] is a declared in-file record (the ABI: its constr tag and exact
   field count, like the spending datum cast). Each field read walks
   the output's inline datum from the context and fails closed on a
   missing (NoDatum), hash-only, or misshapen datum; the arity and tag
   are pinned per use (L1: one cast binds exactly one output; output
   indices are compile-time literals, unrolled like the older route
   unrolls them). The older route reads the same cells untyped
   ([Context.Tx.OutputDatum(<n>).BytesField(<i>) /
   .IntField(<i>)]); twin agreement below is verdict-for-verdict on
   shared fixtures (ruling 18, FAM-2).

   Refusals (checker, no artifact): unknown output fields, a bare
   output record as an operand, in-branch casts, and non-literal
   output indices stay errors.

   No tracked program enrolls here yet: FC06's Claim preimage rides
   redeemer field 0 (no per-arm field reads yet); the battery is
   synthetic with older-route twins (cap-5 precedent). CU-012 enrolled
   through the bare-compare shape (item 4; its port needs no output
   reads — the source's continuation checks stay dropped legs).

   Tests (cells, all through the pinned pluc under direnv):
   + cont_agrees[_o1] — the continuation gate (SignedBy owner,
     strict StartsAfter deadline, both from output 0's inline datum)
     keeps the accept/reject truth table on both routes; the older
     twin admits on the live older route and must agree (default, -O1).
   + shape_agrees[_o1] — missing / hash-only / short / long /
     mistyped-payload datums reject on both routes; the older twin
     admits and must agree (default, -O1).
   + tag_gate — a wrong-tag payload rejects against the default
     record on locked while the older route ignored tags (recorded
     divergence, kept live); the declared-tag port accepts.
   + oob_agrees — output index 1 on a single-output context rejects
     on both routes; the older twin admits and must agree
     (default, -O1).
   + tag_agrees[_o1] (lane 88 r10) — the older Tag read has a locked
     twin now: [.Tag] on the empty-record-bound output var agrees
     verdict-for-verdict with the older gate (default, -O1) over the
     malformed-context battery, with the cost cap (off <= old).
   − refusals — unknown fields, bare records as operands, in-branch
     casts, and non-literal indices stay errors on locked.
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
  let src_path = Filename.temp_file "ep_outdatum_src" ".pascard" in
  let uplc_path = Filename.temp_file "ep_outdatum_uplc" ".uplc" in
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
  let src_path = Filename.temp_file "ep_outdatum_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_outdatum_neg" ".out" in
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

(* Retirement disarmed (lane 88 r10): [assert_cli_retired] is retired
   with it — older twins admit on the live older route and keep the
   vector batteries next to the locked port. *)

let run_pluc uplc_path arg =
  assert_bool "pluc is required for output-datum cells"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ep-outdatum-pluc" ".stdout" in
  let err_path = Filename.temp_file "ep-outdatum-pluc" ".stderr" in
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
  let uplc_path = Filename.temp_file "ep-outdatum-uplc" ".uplc" in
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

(* Locked continuation gate: output [<idx>]'s inline datum carries the
   owner and the deadline; accept iff the owner signs and validity
   starts strictly after the deadline. [tag_opt] declares an explicit
   Constr tag on the record when set. *)
let locked_cont_src_tag idx tag_opt =
  let tag_decl =
    match tag_opt with None -> "" | Some t -> Printf.sprintf " constr %d" t
  in
  Printf.sprintf
    {|program Cap8Cont;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  C = record%s
    owner: PaymentKeyHash;
    deadline: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  Cont: C;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Cont :=
    OutputDatum(ctx.TxInfo, %d) as C;
  require(SignedBy(ctx.TxInfo, Cont.owner));
  require(StartsAfter(ctx.TxInfo.Validity, Cont.deadline));
  accept
end.|} tag_decl idx

(* Older-route twin: the same gate through the untyped positional
   output reads (the D-P ladder shape). *)
let twin_cont_src idx =
  Printf.sprintf
    {|program ContLadder;
params Context
purpose spending
begin
  require Context.Tx.SignedBy(Context.Tx.OutputDatum(%d).BytesField(0));
  require Context.Validity.StartsAfter(Context.Tx.OutputDatum(%d).IntField(1));
  accept
end.
|} idx idx

let neg_shell cast_body check_body =
  Printf.sprintf
    {|program OutNeg;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  C = record
    owner: PaymentKeyHash;
    deadline: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  Cont: C;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
%s
%s
  accept
end.|} cast_body check_body

let good_cast =
  "  Cont :=\n    OutputDatum(ctx.TxInfo, 0) as C;"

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

(* Replace TxInfo field 2 (outputs) item [idx]'s datum (field 2) with
   [datum_value] wholesale. *)
let set_output_datum idx datum_value ctx =
  let replace_at n value fields =
    let rec go i = function
      | [] -> None
      | _ :: rest when i = 0 -> Some (value :: rest)
      | head :: rest -> (
          match go (i - 1) rest with None -> None | Some r -> Some (head :: r))
    in
    go n fields
  in
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) -> (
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

let owner28 = String.make 28 'o'
let other28 = String.make 28 'x'

(* Output 0's inline datum: Constr 0 [B owner; I deadline]. *)
let good_datum owner deadline =
  U.Constr (Z.zero, [ U.B (Bytes.of_string owner); U.I (Z.of_int deadline) ])

let inline datum = U.Constr (Z.of_int 2, [ datum ])

let cont_base ~range ~signatories datum_value =
  let base =
    Fx.to_script_context_data ~signatories
      (Fx.Spending
         {
           Fx.tx_id = "cap8-cont";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 0;
           lovelace_have = 100;
           lovelace_need = 0;
           datum_beneficiary = "ben";
         })
  in
  set_output_datum 0 datum_value (set_valid_range range base)

(* + the continuation gate keeps the expected table on both routes,
   default. The older twin admits on the live older route and must
   agree with the locked port row for row. *)
let run_cont_agrees ~label ~opt =
  let twin =
    compile_cli ~label:("twin cont " ^ label) ~opt (twin_cont_src 0)
  in
  let locked =
    compile_cli ~label:("locked cont " ^ label) ~opt (locked_cont_src_tag 0 None)
  in
  List.iter
    (fun (name, range, signatories, datum_value, want) ->
      let arg = arg_of_data (cont_base ~range ~signatories datum_value) in
      assert_verdict ("twin-cont/" ^ name) want
        (evaluate ("twin-cont/" ^ name) twin arg);
      assert_verdict ("locked-cont/" ^ name) want
        (evaluate ("locked-cont/" ^ name) locked arg))
    [
      ( "accepts",
        test_interval ~lower:1001 ~closed:true,
        [ owner28 ],
        inline (good_datum owner28 1000),
        Accept );
      ( "unsigned-rejects",
        test_interval ~lower:1001 ~closed:true,
        [],
        inline (good_datum owner28 1000),
        Reject );
      ( "at-rejects",
        test_interval ~lower:1000 ~closed:true,
        [ owner28 ],
        inline (good_datum owner28 1000),
        Reject );
      ( "open-below-rejects",
        test_interval ~lower:999 ~closed:false,
        [ owner28 ],
        inline (good_datum owner28 1000),
        Reject );
      ( "open-above-accepts",
        test_interval ~lower:1000 ~closed:false,
        [ owner28 ],
        inline (good_datum owner28 1000),
        Accept );
      ( "wrong-owner-rejects",
        test_interval ~lower:1001 ~closed:true,
        [ owner28 ],
        inline (good_datum other28 1000),
        Reject );
    ]

let test_cont_agrees _ = run_cont_agrees ~label:"default" ~opt:""

let test_cont_agrees_o1 _ = run_cont_agrees ~label:"-O1" ~opt:"1"

(* + malformed output datums reject on both routes, default and -O1.
   Missing and hash-only fail the inline gate; short, long, and
   mistyped payloads fail the exact tag+arity shape. The older twin
   admits on the live older route and must agree row for row. *)
let run_shape_agrees ~label ~opt =
  let twin =
    compile_cli ~label:("twin shape " ^ label) ~opt (twin_cont_src 0)
  in
  let locked =
    compile_cli ~label:("locked shape " ^ label) ~opt (locked_cont_src_tag 0 None)
  in
  let range = test_interval ~lower:1001 ~closed:true in
  List.iter
    (fun (name, datum_value) ->
      let arg = arg_of_data (cont_base ~range ~signatories:[ owner28 ] datum_value) in
      assert_verdict ("twin-shape/" ^ name) Reject
        (evaluate ("twin-shape/" ^ name) twin arg);
      assert_verdict ("locked-shape/" ^ name) Reject
        (evaluate ("locked-shape/" ^ name) locked arg))
    [
      ("missing", U.Constr (Z.zero, []));
      ("hash-only", U.Constr (Z.of_int 1, [ U.B (Bytes.of_string owner28) ]));
      ("short", inline (U.Constr (Z.zero, [ U.B (Bytes.of_string owner28) ])));
      ( "long",
        inline
          (U.Constr
             (Z.zero,
              [
                U.B (Bytes.of_string owner28);
                U.I (Z.of_int 1000);
                U.B (Bytes.of_string other28);
              ])) );
      ( "swapped",
        inline
          (U.Constr
             (Z.zero, [ U.I (Z.of_int 1000); U.B (Bytes.of_string owner28) ]))
      );
    ]

let test_shape_agrees _ = run_shape_agrees ~label:"default" ~opt:""

let test_shape_agrees_o1 _ = run_shape_agrees ~label:"-O1" ~opt:"1"

(* + the Constr tag is part of the pinned shape: a tag-5 payload with
   the right fields rejects against the default (tag-0) record on
   locked, while the older route ignored datum tags and accepted
   (recorded divergence, not a narrowing: every tracked pin and
   program reads tag-0 datums, and the port declares the tag). The
   older twin admits on the live older route and keeps the divergent
   accept. *)
let test_tag_gate _ =
  let twin =
    compile_cli ~label:"twin tag gate" ~opt:"" (twin_cont_src 0)
  in
  let locked =
    compile_cli ~label:"locked tag gate" ~opt:"" (locked_cont_src_tag 0 None)
  in
  let locked_tagged =
    compile_cli ~label:"locked tagged record" ~opt:""
      (locked_cont_src_tag 0 (Some 5))
  in
  let range = test_interval ~lower:1001 ~closed:true in
  let datum_value =
    inline
      (U.Constr
         (Z.of_int 5, [ U.B (Bytes.of_string owner28); U.I (Z.of_int 1000) ]))
  in
  let arg =
    arg_of_data (cont_base ~range ~signatories:[ owner28 ] datum_value)
  in
  assert_verdict "twin-tag/tag-5-divergent-accept" Accept
    (evaluate "twin-tag/tag-5-divergent-accept" twin arg);
  assert_verdict "locked-tag/wrong-tag-rejects" Reject
    (evaluate "locked-tag/wrong-tag-rejects" locked arg);
  assert_verdict "locked-tagged/declared-tag-accepts" Accept
    (evaluate "locked-tagged/declared-tag-accepts" locked_tagged arg)

(* + an out-of-range output index rejects on both routes (the walk
   faults the list builtin; the machine fault is a fail-closed
   reject). The older twin admits on the live older route and must
   agree. *)
let run_oob_agrees ~label ~opt =
  let twin =
    compile_cli ~label:("twin oob " ^ label) ~opt (twin_cont_src 1)
  in
  let locked =
    compile_cli ~label:("locked oob " ^ label) ~opt (locked_cont_src_tag 1 None)
  in
  let range = test_interval ~lower:1001 ~closed:true in
  let arg =
    arg_of_data
      (cont_base ~range ~signatories:[ owner28 ]
         (inline (good_datum owner28 1000)))
  in
  assert_verdict "twin-oob/index-1-rejects" Reject
    (evaluate "twin-oob/index-1-rejects" twin arg);
  assert_verdict "locked-oob/index-1-rejects" Reject
    (evaluate "locked-oob/index-1-rejects" locked arg)

let test_oob_agrees _ = run_oob_agrees ~label:"default" ~opt:""

let test_oob_agrees_o1 _ = run_oob_agrees ~label:"-O1" ~opt:"1"

(* ------------------------------------------------------------------ *)
(* Tag twin (lane 88 r10, item 2): agreement + cost cap                 *)
(* ------------------------------------------------------------------ *)
(* The older route's Tag read ([Context.Tx.OutputDatum(n).Tag]) has a
   locked forward spelling now: [.Tag] on the bound output var ([D.Tag]
   with [D] bound to the empty record — the gate pins arity 0 and no
   tag, exactly the older arity-zero Tag gate). The battery below
   proves verdict-for-verdict agreement between the older program
   (compiled in-process through the product legs now that the
   retirement is disarmed) and the locked twin, default and -O1, over
   a malformed-context battery — plus the cost cap (ledger-context off
   <= old; ON rises only the ruling-18 gate). *)

module Pc = Cabol_pascard.Pascard
module CP = Cabol_common.Check_policy
module Opt = Cabol_common.Optimization_level
module Evalr = Cabol_backend.Eval_reference
module Envelope = Cabol_pascard.Flagship_envelope
module Arts = Cabol_backend.Backend_artifacts

(* Locked Tag twin: output [idx]'s inline datum binds the empty
   record; its Constr tag reads as the validity deadline. *)
let locked_tag_src idx =
  Printf.sprintf
    {|program Cap8Tag;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  BareDatum = record end;
var
  Spend: PlutusV3.SpendingScript;
  D: BareDatum;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  D :=
    OutputDatum(ctx.TxInfo, %d) as BareDatum;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, D.Tag));
  accept
end.|} idx

(* Older-route Tag gate: the same deadline through the untyped
   positional Tag read. *)
let older_tag_src idx =
  Printf.sprintf
    {|program TagGate;
params Context
purpose spending
begin
  require Context.Validity.StartsAtOrAfter(Context.Tx.OutputDatum(%d).Tag);
  accept
end.
|} idx

let tag_artifact_of label outcome =
  match outcome.Cabol_backend.Compile.artifacts with
  | Some arts
    when not
           (Cabol_backend.Diagnostic.has_error
              outcome.Cabol_backend.Compile.diagnostics) ->
      arts
  | _ ->
      assert_failure
        (label ^ " did not compile: "
        ^ String.concat "\n"
            (List.map Cabol_backend.Diagnostic.to_string
               outcome.Cabol_backend.Compile.diagnostics))

let ledger_off_policy () =
  match CP.add_unchecked CP.empty_cli "ledger-context" with
  | Error message -> assert_failure message
  | Ok cli -> CP.merge ~cli ~source:[]

(* Retirement disarmed: the older tag twin compiles on the live product
   route, so the agreement battery below proves the verdicts of the
   artifacts the product route actually ships. *)
let compile_old_tag ~opt src =
  tag_artifact_of "older tag twin"
    (match opt with
    | None -> Pc.compile_source src
    | Some level -> Pc.compile_source_with ~requested_optimization:level src)

let compile_new_tag ~opt ~ledger src =
  let check_policy = if ledger then CP.all_on else ledger_off_policy () in
  tag_artifact_of
    ("locked tag twin" ^ if ledger then " on" else " off")
    (match opt with
    | None -> Pc.compile_source ~check_policy src
    | Some level ->
        Pc.compile_source_with ~requested_optimization:level ~check_policy
          src)

let verdict_of_eval label outcome =
  match outcome with
  | Evalr.Success (Evalr.VConst U.Unit) -> Accept
  | Evalr.Success _ -> assert_failure (label ^ ": non-unit success")
  | Evalr.Failure _ -> Reject
  | Evalr.Unsupported message ->
      assert_failure (label ^ ": unsupported: " ^ message)

(* Malformed-context battery: (name, valid-range, output-datum
   wrapper). Output 0 carries the wrapper; the range defaults are
   replaced per row. *)
let tag_contexts =
  let bare tag = U.Constr (Z.of_int tag, []) in
  [
    ("tag-2-at-2", test_interval ~lower:2 ~closed:true, inline (bare 2));
    ("tag-0-below-5", test_interval ~lower:5 ~closed:true, inline (bare 0));
    ("tag-9-at-9", test_interval ~lower:9 ~closed:true, inline (bare 9));
    ("tag-9-above-5", test_interval ~lower:5 ~closed:true, inline (bare 9));
    ( "fielded-rejects",
      test_interval ~lower:7 ~closed:true,
      inline (U.Constr (Z.of_int 7, [ U.I Z.one ])) );
    ("no-datum-rejects", test_interval ~lower:5 ~closed:true, U.Constr (Z.zero, []));
    ( "hash-only-rejects",
      test_interval ~lower:5 ~closed:true,
      U.Constr (Z.of_int 1, [ U.B (Bytes.of_string "aabbccdd") ]) );
    ("open-accepts", test_interval ~lower:5 ~closed:false, inline (bare 4));
    ("open-edge-accepts", test_interval ~lower:5 ~closed:false, inline (bare 6));
    ("open-rejects", test_interval ~lower:5 ~closed:false, inline (bare 7));
    ( "wrong-od-tag-rejects",
      test_interval ~lower:5 ~closed:true,
      U.Constr (Z.of_int 9, [ U.I (Z.of_int 5) ]) );
    ("bad-range-rejects", U.I (Z.of_int 5), inline (bare 2));
  ]

let tag_ctx_of (range, datum_value) =
  cont_base ~range ~signatories:[] datum_value

let cost_of label arts ctx =
  match Envelope.cost_with_data ~data:(arg_of_data ctx) arts.Arts.uplc_text with
  | Envelope.Measured_cost { cpu; memory } -> (cpu, memory)
  | Envelope.Uncosted reason ->
      assert_failure (label ^ ": uncosted: " ^ reason)

let assert_cost_le ~label (old_cpu, old_mem) (new_cpu, new_mem) =
  assert_bool
    (Printf.sprintf "%s: twin CPU %d <= old CPU %d" label new_cpu old_cpu)
    (new_cpu <= old_cpu);
  assert_bool
    (Printf.sprintf "%s: twin mem %d <= old mem %d" label new_mem old_mem)
    (new_mem <= old_mem)

type reject_kind = Check | Evaluator

let show_kind = function Check -> "check" | Evaluator -> "evaluator"

(* Rejection kind through the pinned pluc: an error term is kind
   [check]; a runtime builtin fault is kind [evaluator] (the measure
   harness's compare gate refuses kind changes). *)
let kind_of_pluc label uplc_text ctx =
  let uplc_path = Filename.temp_file "tagkind" ".uplc" in
  write_file uplc_path uplc_text;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove uplc_path with Sys_error _ -> ()))
    (fun () ->
      let code, stdout, stderr = run_pluc uplc_path (arg_of_data ctx) in
      let _ = code in
      let blob = stdout ^ "\n" ^ stderr in
      if contains blob "error term" || contains blob "Encountered error" then
        Check
      else if
        contains blob "Type mismatch:" || contains blob "Evaluation error:"
      then Evaluator
      else
        assert_failure
          (Printf.sprintf "%s: unclassifiable pluc output: %s" label blob))

let run_tag_agrees ~label ~opt =
  let old_arts = compile_old_tag ~opt (older_tag_src 0) in
  let off_arts = compile_new_tag ~opt ~ledger:false (locked_tag_src 0) in
  let on_arts = compile_new_tag ~opt ~ledger:true (locked_tag_src 0) in
  List.iter
    (fun (name, range, datum_value) ->
      let ctx = tag_ctx_of (range, datum_value) in
      let want = verdict_of_eval ("older/" ^ name)
          (Evalr.evaluate_validator_with_data old_arts ctx) in
      let got_off = verdict_of_eval ("twin-off/" ^ name)
          (Evalr.evaluate_validator_with_data off_arts ctx) in
      let got_on = verdict_of_eval ("twin-on/" ^ name)
          (Evalr.evaluate_validator_with_data on_arts ctx) in
      assert_verdict ("tag-twin-off/" ^ name) want got_off;
      assert_verdict ("tag-twin-on/" ^ name) want got_on;
      (* Reject rows agree on the rejection kind too (check vs
         evaluator), through the pinned pluc — asserted at default.
         Known nuance (not a verdict flip): on a non-Constr validity
         range at -O1, the ledger-on twin rejects with an error term
         (check) where the older route faults the builtin
         (evaluator). The ledger-off twin agrees (evaluator), and the
         already-twinned field-read leg flips identically on the same
         context (off=evaluator, on=check at -O1) — so the Tag leg is
         exonerated; the flip is the shared on-envelope / O1
         interaction. Verdicts agree at both levels. *)
      (match (want, opt) with
      | Accept, _ | _, Some _ -> ()
      | Reject, None ->
          let want_kind = kind_of_pluc ("older/" ^ name) old_arts.Arts.uplc_text ctx in
          let got_off_kind =
            kind_of_pluc ("twin-off/" ^ name) off_arts.Arts.uplc_text ctx
          in
          let got_on_kind =
            kind_of_pluc ("twin-on/" ^ name) on_arts.Arts.uplc_text ctx
          in
          assert_equal
            ~msg:("tag-twin-off-kind/" ^ name)
            ~printer:show_kind want_kind got_off_kind;
          assert_equal
            ~msg:("tag-twin-on-kind/" ^ name)
            ~printer:show_kind want_kind got_on_kind))
    tag_contexts;
  (* Non-vacuous: the boundary accept holds on both routes. *)
  let accept_ctx =
    tag_ctx_of (test_interval ~lower:2 ~closed:true, inline (U.Constr (Z.of_int 2, [])))
  in
  assert_verdict "older/tag-2-at-2 accepts" Accept
    (verdict_of_eval "older/tag-2-at-2"
       (Evalr.evaluate_validator_with_data old_arts accept_ctx));
  assert_verdict "twin/tag-2-at-2 accepts" Accept
    (verdict_of_eval "twin/tag-2-at-2"
       (Evalr.evaluate_validator_with_data off_arts accept_ctx));
  (* Out-of-range output: index 1 on a single-output context rejects
     on both routes (the walk faults the list builtin). *)
  let oob_ctx =
    tag_ctx_of (test_interval ~lower:5 ~closed:true, inline (U.Constr (Z.zero, [])))
  in
  (* Lane 88 r12 (BL-1/B2): TxInfo envelope and ScriptInfo
     purpose/arity rows on the boundary accept context. The Tag leg's
     StartsAtOrAfter stages the TxInfo envelope, so the ledger-on twin
     rejects tag/arity mutants the older route accepts (twin-strict-
     by-envelope, same class as the twin's documented arity
     strictness); ledger-off agrees with the older route. The
     Spending+datum cast gates ScriptInfo on the checked artifacts;
     the datum itself travels in the TxInfo outputs, so a short SI
     still accepts ledger-off. Rejection kinds pinned at default
     (the battery convention); the si-int evaluator/checker split is
     the documented D2 interaction, not a verdict flip. *)
  let env_base =
    tag_ctx_of
      (test_interval ~lower:2 ~closed:true, inline (U.Constr (Z.of_int 2, [])))
  in
  let env_txinfo_fields =
    match env_base with
    | U.Constr (_, U.Constr (_, fields) :: _) -> fields
    | _ -> assert_failure "tag envelope: TxInfo not Constr"
  in
  let env_with_txinfo tx =
    match env_base with
    | U.Constr (sc_tag, _ :: sc_rest) -> U.Constr (sc_tag, tx :: sc_rest)
    | _ -> assert_failure "tag envelope: ScriptContext not Constr"
  in
  let env_si_fields =
    match env_base with
    | U.Constr (_, [ _; _; U.Constr (_, fields) ]) -> fields
    | _ -> assert_failure "tag envelope: ScriptInfo not Constr"
  in
  let env_with_si si =
    match env_base with
    | U.Constr (sc_tag, [ tx; rd; _ ]) -> U.Constr (sc_tag, [ tx; rd; si ])
    | _ -> assert_failure "tag envelope: ScriptContext not Constr"
  in
  let env_drop_last fs =
    match List.rev fs with _ :: rest -> List.rev rest | [] -> []
  in
  let env_tx tag fs =
    env_with_txinfo (U.Constr (Z.of_int tag, fs))
  in
  let env_si tag fs = env_with_si (U.Constr (Z.of_int tag, fs)) in
  let env_policy28 = U.B (Bytes.make 28 'p') in
  let env_cred28 = U.Constr (Z.zero, [ U.B (Bytes.make 28 'q') ]) in
  let env_rows =
    [
      ("txinfo-tag1", Reject, Accept, Reject, env_tx 1 env_txinfo_fields);
      ( "txinfo-arity15",
        Accept,
        Accept,
        Reject,
        env_tx 0 (env_drop_last env_txinfo_fields) );
      ( "txinfo-arity17",
        Accept,
        Accept,
        Reject,
        env_tx 0 (env_txinfo_fields @ [ U.I Z.zero ]) );
      ( "txinfo-int",
        Reject,
        Reject,
        Reject,
        env_with_txinfo (U.I (Z.of_int 7)) );
      ("si-minting", Reject, Reject, Reject, env_si 0 [ env_policy28 ]);
      ("si-rewarding", Reject, Reject, Reject, env_si 2 [ env_cred28 ]);
      ( "si-arity-plus1",
        Reject,
        Accept,
        Reject,
        env_si 1 (env_si_fields @ [ U.I Z.zero ]) );
      ( "si-arity-minus1",
        Reject,
        Accept,
        Reject,
        env_si 1 (env_drop_last env_si_fields) );
      ( "si-int",
        Reject,
        Reject,
        Reject,
        env_with_si (U.I (Z.of_int 7)) );
    ]
  in
  List.iter
    (fun (name, old, off, on, ctx) ->
      assert_verdict ("tag-twin-older/" ^ name) old
        (verdict_of_eval ("tag-twin-older/" ^ name)
           (Evalr.evaluate_validator_with_data old_arts ctx));
      assert_verdict ("tag-twin-off/" ^ name) off
        (verdict_of_eval ("tag-twin-off/" ^ name)
           (Evalr.evaluate_validator_with_data off_arts ctx));
      assert_verdict ("tag-twin-on/" ^ name) on
        (verdict_of_eval ("tag-twin-on/" ^ name)
           (Evalr.evaluate_validator_with_data on_arts ctx)))
    env_rows;
  (match opt with
  | Some _ -> ()
  | None ->
      (* [None] pins an accept; [Some kind] pins a rejection kind. *)
      let env_kinds =
        [
          ("txinfo-tag1", Some Check, None, Some Check);
          ("txinfo-arity15", None, None, Some Check);
          ("txinfo-arity17", None, None, Some Check);
          ("txinfo-int", Some Evaluator, Some Evaluator, Some Evaluator);
          ("si-minting", Some Check, Some Check, Some Check);
          ("si-arity-plus1", Some Check, None, Some Check);
          ("si-arity-minus1", Some Check, None, Some Check);
          ("si-int", Some Check, Some Evaluator, Some Evaluator);
        ]
      in
      let kind_of arts ctx =
        kind_of_pluc "tag-envelope" arts.Arts.uplc_text ctx
      in
      let ctx_of_name name =
        match
          List.find_opt (fun (n, _, _, _, _) -> n = name) env_rows
        with
        | Some (_, _, _, _, ctx) -> ctx
        | None -> assert_failure ("tag envelope: no row " ^ name)
      in
      List.iter
        (fun (name, old_k, off_k, on_k) ->
          let ctx = ctx_of_name name in
          let show_k = function
            | None -> "accept"
            | Some Check -> "check"
            | Some Evaluator -> "evaluator"
          in
          let verdict_kind arts =
            match
              verdict_of_eval "tag-envelope-kind"
                (Evalr.evaluate_validator_with_data arts ctx)
            with
            | Accept -> None
            | Reject -> Some (kind_of arts ctx)
          in
          assert_equal ~msg:("tag-twin-older-kind/" ^ name) ~printer:show_k
            old_k (verdict_kind old_arts);
          assert_equal ~msg:("tag-twin-off-kind/" ^ name) ~printer:show_k
            off_k (verdict_kind off_arts);
          assert_equal ~msg:("tag-twin-on-kind/" ^ name) ~printer:show_k
            on_k (verdict_kind on_arts))
        env_kinds);
  let old_oob = compile_old_tag ~opt (older_tag_src 1) in
  let off_oob = compile_new_tag ~opt ~ledger:false (locked_tag_src 1) in
  assert_verdict "older/tag-oob rejects" Reject
    (verdict_of_eval "older/tag-oob"
       (Evalr.evaluate_validator_with_data old_oob oob_ctx));
  assert_verdict "twin-off/tag-oob rejects" Reject
    (verdict_of_eval "twin-off/tag-oob"
       (Evalr.evaluate_validator_with_data off_oob oob_ctx));
  (* Cost cap on the accept path: ledger-context off <= old; the ON
     column is reported for the ruling-18 gate. (pluc emits no cost
     line for error-term failures, so reject paths are
     verdict-agreement only — in-process evaluation above.) *)
  let ctx =
    tag_ctx_of
      (test_interval ~lower:2 ~closed:true, inline (U.Constr (Z.of_int 2, [])))
  in
  let old_cost = cost_of "old/accept" old_arts ctx in
  let off_cost = cost_of "twin-off/accept" off_arts ctx in
  let on_cost = cost_of "twin-on/accept" on_arts ctx in
  let show (cpu, mem) = Printf.sprintf "%d/%d" cpu mem in
  Printf.printf "tag-twin cost %s accept: old=%s off=%s on=%s\n%!" label
    (show old_cost) (show off_cost) (show on_cost);
  assert_cost_le ~label:("tag-twin/" ^ label ^ "/accept") old_cost off_cost

let test_tag_agrees _ = run_tag_agrees ~label:"default" ~opt:None

let test_tag_agrees_o1 _ = run_tag_agrees ~label:"-O1" ~opt:(Some Opt.O1)

(* − located checker refusals, no artifact: unknown output fields, a
   bare output record as an operand, an output cast in a branch, and
   a non-literal output index stay errors. *)
let test_refusals _ =
  assert_cli_refuses ~label:"unknown output field" ~code:"PASC-EP-E008"
    (neg_shell good_cast
       "  require(StartsAfter(ctx.TxInfo.Validity, Cont.nope));");
  assert_cli_refuses ~label:"bare output record as bytes operand"
    ~code:"PASC-EP-E008"
    (neg_shell good_cast "  require(SignedBy(ctx.TxInfo, Cont));");
  assert_cli_refuses ~label:"bare output record as int operand"
    ~code:"PASC-EP-E008"
    (neg_shell good_cast
       "  require(StartsAfter(ctx.TxInfo.Validity, Cont));");
  assert_cli_refuses ~label:"output cast in a branch" ~code:"PASC-EP-E007"
    {|program OutNegBranch;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  C = record
    owner: PaymentKeyHash;
    deadline: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  Cont: C;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  case ctx.Redeemer of
    constr 0:
      Cont :=
        OutputDatum(ctx.TxInfo, 0) as C;
      accept;
    constr 1:
      accept;
  end;
end.|};
  assert_cli_refuses ~label:"non-literal output index" ~code:"PASC-EP-E002"
    {|program OutNegIndex;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  C = record
    owner: PaymentKeyHash;
    deadline: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  Cont: C;
  n: Integer;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  Cont :=
    OutputDatum(ctx.TxInfo, n) as C;
  accept
end.|}

let suite =
  "ep-output-datum"
  >::: [
         "continuation gate agrees on twin and locked" >:: test_cont_agrees;
         "continuation gate agrees at -O1" >:: test_cont_agrees_o1;
         "malformed datums reject on twin and locked" >:: test_shape_agrees;
         "malformed datums reject at -O1" >:: test_shape_agrees_o1;
         "Constr tag pinned; declared-tag port accepts, twin keeps divergent accept"
         >:: test_tag_gate;
         "out-of-range output rejects on twin and locked" >:: test_oob_agrees;
         "out-of-range output rejects at -O1" >:: test_oob_agrees_o1;
         "tag twin agrees with the older Tag gate" >:: test_tag_agrees;
         "tag twin agrees with the older Tag gate at -O1" >:: test_tag_agrees_o1;
         "checker refusals (E007/E008/E002 locked)" >:: test_refusals;
       ]

let () = run_test_tt_main suite
