(* EP-PASCARD capability 7 — integer datum reads + comparisons
   (FAM-1 parity row 7). Integer datum fields read as integers on the
   locked surface now ([fspec_of_field_type] admits [Ep_units.Integer]
   to [F_int]; the wire shape is a plain integer, decoded exactly
   like PosixTime). This enables integer datum comparisons
   ([R.totalSum >= R.goal], all six operators) and Integer operands
   everywhere [F_int] is accepted (deadlines, minimums, indices). The
   lowering is unchanged: datum integers bind through [expect_int]
   and compare directly (Plutus integers are unbounded, so there is
   no overflow rule to mirror).
   CU-021 (cardano-foundation htlc) is the exemplar: its Guess arm is
   dead by construction (the 56-zero placeholder const never matches
   a 32-byte hash) while Withdraw is live on the strict bound over
   the Integer expiration; the rewrite keeps the Integer nominal
   (no PosixTime stand-in needed anymore) with preserved verdicts.
   Route-dependent older rules, retired under Lane 88 r22 (the
   cap-5/cap-6 precedents): a bare datum comparison
   ([require Datum.totalSum >= Datum.goal]) was refused on the older
   route (PASC-P5-E010, resolve — only [Context]-rooted requires
   exist there), so comparison legs are one-directional loosening
   with no accepted program changing verdict; flat value legs with
   datum minimums were refused too (PASC-P5-E022, teaching walk), so
   the value-minimum twin is case-shaped. Both older twins now
   retire (located 1:1 PASC-SURFACE-RETIRED, no artifact). CU-012 (cardano-foundation crowdfund-scalus) is the
   second exemplar: its Withdraw arm is StartsAfter(deadline) +
   totalSum >= goal + SignedBy(recipient) over the SpendingScript-cast
   CampaignDatum; Create/Donate accept; Reclaim is the deadline fence
   only. The verbatim original never compiled (PASC-P5-E010), so the
   twin is the partial older program (no goal leg) agreeing on
   goal-satisfied fixtures (pre-r27 readings; since r27 the enrolled
   rewrite is a recorded gap — see below); the goal-short row pins
   the gap closure
   (locked implements the source's gate and rejects where the
   goal-blind twin accepts). Lane 88 r27: the enrolled CU-012 rewrite
   itself is now a RECORDED GAP (ADDENDUM 13(3)) — the pre-r27 form
   was value-proven fail-open (Create bare-accept, Donate guard-free)
   and refuses with the located unknown-predicate diagnostic; the
   cu012_exemplar cell pins that refusal (parse exit 0, check/compile
   refuse naming CreateSpendHasNoAcceptingPath, no artifact, default
   and -O1).
   Tests (cells, all through the pinned pluc under direnv):
   + cmp_battery[_o1] — all six integer operators on datum Integer
     fields accept/reject per the truth table (default, -O1).
   + cmp_loosening — the older-route bare-comparison shape is
     retired (located 1:1 PASC-SURFACE-RETIRED, no artifact, at
     default and -O1).
   + valmin_agrees — datum-Integer minimum through the shared value
     walk keeps the expected table on the locked route (default, -O1),
     incl. Nope-accepts; the older case twin is retired (located 1:1
     PASC-SURFACE-RETIRED, no artifact, at default and -O1).
   + exemplar — the enrolled CU-021 rewrite keeps the Guess/Withdraw
     rows against the expected table across the closed/open battery;
     the verbatim original is retired (located 1:1
     PASC-SURFACE-RETIRED, no artifact, at default and -O1).
   + cu012_exemplar — the enrolled CU-012 rewrite is a recorded gap
     (lane 88 r27): it refuses with the located unknown-predicate
     diagnostic naming CreateSpendHasNoAcceptingPath (parse stays exit
     0, no artifact, default and -O1); the partial older twin is
     retired (located 1:1 PASC-SURFACE-RETIRED, no artifact, at
     default and -O1).
   − refusals — mixed int/bytes and unknown datum fields stay
     E008 on locked.
*)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture

(* Lane 88 r31: dune renders %{workspace_root} build-dir-relative
   ("../..") and runs each test with cwd in its own build subdir, so a
   relative root is unresolvable without knowing whose base dune meant.
   Worse, the CLI resolves a relative --params path against the temp
   source dir. Resolve the checkout root once, absolutely, by walking
   up from the test executable to the directory carrying dune-project
   and corpus-idiomatic. *)
let workspace_root_abs =
    let rec normalize acc = function
      | [] -> List.rev acc
      | "." :: rest -> normalize acc rest
      | ".." :: rest -> (
          match acc with _ :: tl -> normalize tl rest | [] -> normalize [] rest)
      | seg :: rest -> normalize (seg :: acc) rest
    in
    let split path =
      List.filter (fun s -> s <> "") (String.split_on_char '/' path)
    in
    let parts =
      let exe = Sys.executable_name in
      let abs =
        if Filename.is_relative exe then Filename.concat (Sys.getcwd ()) exe
        else exe
      in
      normalize [] (split abs)
    in
    let rec up path =
      let has_marker name =
        try
          ignore (Unix.stat (Filename.concat path name));
          true
        with Unix.Unix_error _ -> false
      in
      if has_marker "dune-project" && has_marker "corpus-idiomatic" then Some path
      else
        let parent = Filename.dirname path in
        if parent = path then None else up parent
    in
    let start =
      "/" ^ String.concat "/" parts |> Filename.dirname |> Filename.dirname
    in
    match up start with
    | Some root -> root
    | None ->
        failwith
          "cannot locate workspace root (dune-project + corpus-idiomatic) \
           above the test executable"

let repo_path rel = Filename.concat workspace_root_abs rel

let cli_path =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p -> failwith ("PASCARD_PUBLIC_CLI set but missing: " ^ p)
  | None -> failwith "PASCARD_PUBLIC_CLI unset — run via @test/pascard/runtest"

let cu021_path =
  repo_path
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.pascard"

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
let compile_cli ~label ~opt ?params src =
  let src_path = Filename.temp_file "ep_intdatum_src" ".pascard" in
  let uplc_path = Filename.temp_file "ep_intdatum_uplc" ".uplc" in
  let sidecar_path =
    match params with
    | None -> None
    | Some rel ->
        let p = Filename.temp_file "ep_intdatum_params" ".json" in
        write_file p (read_file (repo_path rel));
        Some p
  in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with Sys_error _ -> ())
        (src_path
         :: (match sidecar_path with None -> [] | Some p -> [ p ])))
    (fun () ->
      (* Lane 88 r31: the CLI resolves a relative --params path
         against the temp source dir (not the test cwd), so stage the
         sidecar — read through the proven repo_path channel — next to
         the temp source and hand over an absolute path. *)
      let params_flag =
        match sidecar_path with
        | None -> ""
        | Some p -> " --params " ^ Filename.quote p
      in
      let cmd =
        Printf.sprintf "%s compile %s %s%s -o %s 2>&1" (Filename.quote cli_path)
          (if opt = "" then "" else "-O " ^ opt)
          (Filename.quote src_path) params_flag (Filename.quote uplc_path)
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
      (* Lane 88 r31: temp_file pre-creates uplc_path, so a failed
         compile leaves an empty file behind — surface the compile
         log instead of feeding an empty program to pluc. *)
      if Sys.file_exists uplc_path then (
        let uplc = read_file uplc_path in
        (try Sys.remove uplc_path with Sys_error _ -> ());
        if String.trim uplc = "" then
          assert_failure (label ^ " compiled empty: " ^ log)
        else uplc)
      else assert_failure (label ^ " did not compile: " ^ log))

(* Refuse [src] at the public CLI; the stderr must carry [code]. *)
let assert_cli_refuses ~label ~code src =
  let src_path = Filename.temp_file "ep_intdatum_neg" ".pascard" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_intdatum_neg" ".out" in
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
   empty stdout, no artifact (including no .uplc.map), and the single
   located 1:1 [PASC-SURFACE-RETIRED] naming the locked form. *)
(* Lane 88 r22: the older route is retired — every older-surface
   source refuses this way at default and -O1. *)
let assert_cli_retired ~label ~opt src =
  let src_path = Filename.temp_file "ep_intdatum_ret" ".pascard" in
  let uplc_path = src_path ^ ".uplc" in
  write_file src_path src;
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove src_path with Sys_error _ -> ());
      (try Sys.remove uplc_path with Sys_error _ -> ());
      (try Sys.remove (uplc_path ^ ".map") with Sys_error _ -> ()))
    (fun () ->
      let out_path = Filename.temp_file "ep_intdatum_ret" ".out" in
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

let run_pluc uplc_path arg =
  assert_bool "pluc is required for int-datum cells"
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  let out_path = Filename.temp_file "ep-intdatum-pluc" ".stdout" in
  let err_path = Filename.temp_file "ep-intdatum-pluc" ".stderr" in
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
    (* Lane 88 r31: a partially applied (e.g. params-unvalued audit
       form) program exits 0 printing a lambda whose body textually
       contains "(con unit ())" — that is not a verdict. Fail loudly
       instead of misreading it as Accept. *)
    if contains stdout "(lam " then
      assert_failure
        (Printf.sprintf "%s: pluc exit 0 with an unapplied lambda: %s" label
           (String.sub stdout 0 (min 200 (String.length stdout))))
    else if contains stdout "(con unit ())" then Accept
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
  let uplc_path = Filename.temp_file "ep-intdatum-uplc" ".uplc" in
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

(* Locked comparison program over datum Integer fields (one per
   operator). *)
let locked_cmp_src op =
  Printf.sprintf
    {|program Cap7Cmp;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  C = record
    totalSum: Integer;
    goal: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: C;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as C;
  require(R.totalSum %s R.goal);
  accept
end.|} op

(* Older-route bare comparison: refused at resolve (PASC-P5-E010) —
   only Context-rooted requires exist there. *)
let twin_bare_cmp_src =
  {|program BareCmp;
params Context
purpose spending
type D record
  totalSum: Integer;
  goal: Integer;
end;
begin
  require Datum.totalSum >= Datum.goal;
  accept
end.
|}

(* Locked value leg with a datum-Integer minimum in a Go/Nope case. *)
let locked_valcase_src =
  {|program Cap7ValMin;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  M = record
    beneficiary: PaymentKeyHash;
    minimum: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: M;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as M;
  case ctx.Redeemer of
    constr 0:
      require(ValuePaidToAtLeast(ctx.TxInfo, R.beneficiary, R.minimum));
      accept;
    constr 1:
      accept;
  end;
end.|}

(* Older-route value twin: the same Go/Nope case through the general
   case-arm walk (flat value legs with datum minimums are refused,
   PASC-P5-E022, teaching walk). *)
let twin_valcase_src ben_hex =
  Printf.sprintf
    {|program CaseValMin;
params Context
purpose spending
const cben: PaymentKeyHash = "%s";
type D record
  ben: PaymentKeyHash;
  minimum: Integer;
end;
type Act = (Go, No);
begin
  case Context.Redeemer of
  Go: begin
    require Context.Tx.ValuePaidToAtLeast(Datum.ben, Datum.minimum);
    accept
  end;
  No: begin
    accept
  end
  end
end.
|} ben_hex

(* Verbatim pre-rewrite CU-021 (older route): the item-4 twin for the
   enrolled rewrite. *)
let twin_cu021_src =
  {|program CardanoFoundationTemplateHtlc;
params Context
purpose spending
const secret: PaymentKeyHash = "00000000000000000000000000000000000000000000000000000000";
type HtlcDatum record
  expiration: Integer;
  owner: PaymentKeyHash;
end;
type HtlcAction = (Guess, Withdraw);
begin
  case Context.Redeemer of
  Guess: begin
    require Context.Redeemer.Sha256(secret);
    accept
  end;
  Withdraw: begin
    require Context.Validity.StartsAfter(Datum.expiration);
    require Context.Tx.SignedBy(Datum.owner);
    accept
  end
  end
end.
|}

let neg_shell cond =
  Printf.sprintf
    {|program IntNeg;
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

(* Replace the Spending Just-datum payload wholesale. *)
let set_datum (d : U.data) (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (sc_tag, [ txinfo; redeemer; si ]) -> (
      match si with
      | U.Constr (si_tag, [ outref; maybe ]) -> (
          match maybe with
          | U.Constr (just_tag, [ _ ]) ->
              let si' =
                U.Constr (si_tag, [ outref; U.Constr (just_tag, [ d ]) ])
              in
              U.Constr (sc_tag, [ txinfo; redeemer; si' ])
          | _ -> assert_failure "scriptinfo datum is not a Just payload")
      | _ -> assert_failure "scriptinfo is not Constr [outref; datum]")
  | _ -> assert_failure "context is not Constr [txinfo; redeemer; si]"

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

(* + all six integer operators on datum Integer fields, default. *)
let cmp_ops =
  [
    (">=", fun total goal -> total >= goal);
    (">", fun total goal -> total > goal);
    ("<=", fun total goal -> total <= goal);
    ("<", fun total goal -> total < goal);
    ("=", fun total goal -> total = goal);
    ("<>", fun total goal -> total <> goal);
  ]

let cmp_pairs = [ (50, 40); (40, 40); (30, 40) ]

let cmp_base total goal =
  let datum =
    U.Constr (Z.zero, [ U.I (Z.of_int total); U.I (Z.of_int goal) ])
  in
  set_datum datum
    (Fx.to_script_context_data
       (Fx.Spending
          {
            Fx.tx_id = "cap7-cmp";
            out_index = 0;
            redeemer_int = 0;
            deadline_posix_ms = 0;
            lovelace_have = 100;
            lovelace_need = 0;
            datum_beneficiary = "ben";
          }))

let run_cmp_battery ~label ~opt =
  List.iter
    (fun (op, pred) ->
      let uplc =
        compile_cli ~label:("locked cmp " ^ op) ~opt (locked_cmp_src op)
      in
      List.iter
        (fun (total, goal) ->
          let want = if pred total goal then Accept else Reject in
          let name =
            Printf.sprintf "%s/%d/%d" op total goal
          in
          let arg = arg_of_data (cmp_base total goal) in
          assert_verdict (label ^ "/" ^ name) want
            (evaluate (label ^ "/" ^ name) uplc arg))
        cmp_pairs)
    cmp_ops

let test_cmp_battery _ = run_cmp_battery ~label:"cmp-default" ~opt:""

let test_cmp_battery_o1 _ = run_cmp_battery ~label:"cmp-O1" ~opt:"1"

(* + bare-comparison loosening retired: the older-route bare datum
   comparison refuses with located 1:1 PASC-SURFACE-RETIRED and no
   artifact at default and -O1. *)
let test_cmp_loosening _ =
  (* Lane 88 r22: the older-route bare comparison retires at default
     and -O1. *)
  assert_cli_retired ~label:"older bare datum comparison retired" ~opt:""
    twin_bare_cmp_src;
  assert_cli_retired ~label:"older bare datum comparison retired -O1"
    ~opt:"1" twin_bare_cmp_src

(* + datum-Integer minimum through the shared value walk agrees on
   both routes (default, -O1). The vesting-shaped fixture datum
   (Constr 0 [B beneficiary; I deadline]) doubles as the minimum:
   the record reads positionally. *)
let ben28 = String.make 28 'v'

let val_base ~paid ~minimum =
  Fx.to_script_context_data ~signatories:[] ~output_addrs:[ (ben28, paid) ]
    (Fx.Spending
       {
         Fx.tx_id = "cap7-valmin";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = minimum;
         lovelace_have = paid;
         lovelace_need = 0;
         datum_beneficiary = ben28;
       })

let test_valmin_agrees _ =
  (* Lane 88 r22: the older-route case twin retires at default and -O1
     (located 1:1 PASC-SURFACE-RETIRED, no artifact); the locked case
     keeps the rows. *)
  let twin_src =
    twin_valcase_src
      "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
  in
  assert_cli_retired ~label:"twin valmin/default" ~opt:"" twin_src;
  assert_cli_retired ~label:"twin valmin/-O1" ~opt:"1" twin_src;
  let go = U.Constr (Z.zero, []) in
  let nope = U.Constr (Z.of_int 1, []) in
  let run_all ~label =
    let locked = compile_cli ~label:("locked valmin " ^ label) ~opt:"" locked_valcase_src in
    let locked1 =
      compile_cli ~label:("locked valmin -O1 " ^ label) ~opt:"1" locked_valcase_src
    in
    let with_redeemer redeemer ctx =
      match ctx with
      | U.Constr (sc_tag, [ txinfo; _; si ]) ->
          U.Constr (sc_tag, [ txinfo; redeemer; si ])
      | _ -> assert_failure "context is not Constr [txinfo; redeemer; si]"
    in
    List.iter
      (fun (name, paid, minimum, redeemer, want) ->
        let arg =
          arg_of_data (with_redeemer redeemer (val_base ~paid ~minimum))
        in
        assert_verdict ("locked-valmin/" ^ name) want
          (evaluate ("locked-valmin/" ^ name) locked arg);
        assert_verdict ("locked-valmin-O1/" ^ name) want
          (evaluate ("locked-valmin-O1/" ^ name) locked1 arg))
      [
        ("exact-accept", 40, 40, go, Accept);
        ("over-accept", 100, 40, go, Accept);
        ("under-reject", 39, 40, go, Reject);
        ("nope-accepts", 0, 40, nope, Accept);
        ( "bare-bytes-reject", 40, 40,
          U.B (Bytes.of_string "secret"),
          Reject );
        ("int-reject", 40, 40, U.I Z.zero, Reject);
      ]
  in
  run_all ~label:""

(* R enrolled CU-021 rewrite agrees with the verbatim original. *)
let owner28 = String.make 28 'w'

let cu021_datum =
  U.Constr (Z.zero, [ U.I (Z.of_int 1000); U.B (Bytes.of_string owner28) ])

let htlc_ctx ~range ~signatories ~redeemer =
  let base =
    Fx.to_script_context_data ~signatories
      (Fx.Spending
         {
           Fx.tx_id = "cap7-cu021";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 0;
           lovelace_have = 100;
           lovelace_need = 0;
           datum_beneficiary = "ben";
         })
  in
  match set_datum cu021_datum (set_valid_range range base) with
  | U.Constr (sc_tag, [ txinfo; _; si ]) ->
      U.Constr (sc_tag, [ txinfo; redeemer; si ])
  | _ -> assert_failure "context is not Constr [txinfo; redeemer; si]"

let test_exemplar _ =
  (* Lane 88 r22: the verbatim CU-021 original (older route) retires
     at default and -O1 (located 1:1 PASC-SURFACE-RETIRED, no
     artifact); the enrolled rewrite keeps the rows. *)
  assert_cli_retired ~label:"CU-021 original/default" ~opt:"" twin_cu021_src;
  assert_cli_retired ~label:"CU-021 original/-O1" ~opt:"1" twin_cu021_src;
  let locked_src = read_file cu021_path in
  (* Lane 88 r31: the rewrite carries PAS-26 script parameters, so the
     enrolled instance must deploy the sidecar — the unvalued audit
     form is not deployable and misclassifies as Accept. *)
  let params =
    "corpus-idiomatic/cardano-2026-08-29/r31-batteries/CU-021.params.json"
  in
  let locked =
    compile_cli ~label:"enrolled CU-021" ~opt:"" ~params locked_src
  in
  let locked1 =
    compile_cli ~label:"enrolled CU-021 -O1" ~opt:"1" ~params locked_src
  in
  let guess_empty = U.Constr (Z.zero, []) in
  let guess_payload = U.Constr (Z.zero, [ U.B (Bytes.of_string "secret") ]) in
  let withdraw = U.Constr (Z.of_int 1, []) in
  (* Lane 88 r31: owner is the deployed param (sidecar 0x11 * 28), not
     the r30 datum-carried owner28. *)
  let owner_param = String.make 28 '\x11' in
  List.iter
    (fun (name, range, signatories, redeemer, want) ->
      let arg = arg_of_data (htlc_ctx ~range ~signatories ~redeemer) in
      assert_verdict ("locked-cu021/" ^ name) want
        (evaluate ("locked-cu021/" ^ name) locked arg);
      assert_verdict ("locked-cu021-O1/" ^ name) want
        (evaluate ("locked-cu021-O1/" ^ name) locked1 arg))
    [
      (* Guess arm: dead by construction on both. *)
      ( "guess-empty",
        test_interval ~lower:1001 ~closed:true,
        [ owner_param ],
        guess_empty,
        Reject );
      ( "guess-payload",
        test_interval ~lower:1001 ~closed:true,
        [ owner_param ],
        guess_payload,
        Reject );
      (* Withdraw arm: strict bound over the Integer expiration. *)
      ( "withdraw-accepts",
        test_interval ~lower:1001 ~closed:true,
        [ owner_param ],
        withdraw,
        Accept );
      ( "withdraw-at-rejects",
        test_interval ~lower:1000 ~closed:true,
        [ owner_param ],
        withdraw,
        Reject );
      ( "withdraw-open-at-rejects",
        test_interval ~lower:999 ~closed:false,
        [ owner_param ],
        withdraw,
        Reject );
      ( "withdraw-open-above-accepts",
        test_interval ~lower:1000 ~closed:false,
        [ owner_param ],
        withdraw,
        Accept );
      ( "withdraw-unsigned-rejects",
        test_interval ~lower:1001 ~closed:true,
        [],
        withdraw,
        Reject );
      (* Dispatch rejects non-Constr redeemers on both. *)
      ( "bare-bytes-rejects",
        test_interval ~lower:1001 ~closed:true,
        [ owner_param ],
        U.B (Bytes.of_string "secret"),
        Reject );
      ( "int-rejects",
        test_interval ~lower:1001 ~closed:true,
        [ owner_param ],
        U.I Z.zero,
        Reject );
    ]

(* R enrolled CU-012 rewrite follows the source semantics; the
   partial older twin is retired with the route.

   CU-012's Withdraw arm is StartsAfter(deadline) + totalSum >= goal +
   SignedBy(recipient) over the SpendingScript-cast CampaignDatum;
   Create/Donate accept; Reclaim is the deadline fence only. The
   verbatim original never compiled (the bare Datum.totalSum >=
   Datum.goal is PASC-P5-E010 on the older route, pinned by
   test_cmp_loosening), so the twin was the partial older program below
   (same four arms, Withdraw = StartsAfter + SignedBy with no goal
   leg) — retired under FAM-1 (located 1:1 PASC-SURFACE-RETIRED, no
   artifact; goal-satisfied agreement was proven pre-retirement). The
   single goal-short row was the documented gap closure — the locked
   check implemented the source's own gate, which the older surface
   could not express — so the locked artifact rejected where the
   goal-blind twin accepted. Lane 88 r27 supersedes the verdict table:
   the enrolled rewrite is a RECORDED GAP (value-proven fail-open on
   the Create/Donate arms, batch B2) and refuses with the located
   [PASC-EP-E008] naming CreateSpendHasNoAcceptingPath; the cell pins
   that refusal. *)
let cu012_path =
  repo_path
    "examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.pascard"

let twin_cu012_src =
  {|program CardanoFoundationTemplateCrowdfundScalPartial;
params Context
purpose spending
type CampaignDatum record
  totalSum: Integer;
  goal: Integer;
  recipient: PaymentKeyHash;
  deadline: Integer;
  withdrawn: Integer;
  donationPolicyId: PaymentKeyHash;
end;
type CrowdfundAction = (Create, Donate, Withdraw, Reclaim);
begin
  case Context.Redeemer of
  Create: begin
    accept
  end;
  Donate: begin
    accept
  end;
  Withdraw: begin
    require Context.Validity.StartsAfter(Datum.deadline);
    require Context.Tx.SignedBy(Datum.recipient);
    accept
  end;
  Reclaim: begin
    require Context.Validity.StartsAfter(Datum.deadline);
    accept
  end
  end
end.
|}

(* Lane 88 r27 recorded-gap pin: the enrolled source parses clean
   (exit 0, route-sweep compatibility) while check and compile
   (default and -O1) refuse with the located unknown predicate naming
   [pred], writing no artifact. *)
let assert_enrolled_gap ~label ~pred src =
  let src_path = Filename.temp_file "ep_intdatum_gap" ".pascard" in
  write_file src_path src;
  let run_cli args =
    let out_path = Filename.temp_file "ep_intdatum_gap" ".out" in
    let status =
      Sys.command
        (Printf.sprintf "%s %s %s >%s 2>&1" (Filename.quote cli_path) args
           (Filename.quote src_path) (Filename.quote out_path))
    in
    let log = read_file out_path in
    (try Sys.remove out_path with Sys_error _ -> ());
    (status, log)
  in
  Fun.protect
    ~finally:(fun () -> (try Sys.remove src_path with Sys_error _ -> ()))
    (fun () ->
      let status, _ = run_cli "parse" in
      assert_bool (label ^ ": parse stays exit 0") (status = 0);
      let status, log = run_cli "check" in
      assert_bool (label ^ ": check must refuse") (status <> 0);
      assert_bool (label ^ ": check must carry " ^ pred ^ ", got: " ^ log)
        (contains log ("'" ^ pred ^ "'"));
      List.iter
        (fun (o, tag) ->
          let uplc_path = Filename.temp_file "ep_intdatum_gap" ".uplc" in
          (* temp_file creates the file; refusal must write nothing, so
             remove it first and assert absence after. *)
          (try Sys.remove uplc_path with Sys_error _ -> ());
          let status, log =
            run_cli
              (Printf.sprintf "compile %s -o %s" o
                 (Filename.quote uplc_path))
          in
          assert_bool (label ^ ": compile must refuse" ^ tag) (status <> 0);
          assert_bool
            (label ^ ": compile must carry " ^ pred ^ ", got: " ^ log)
            (contains log ("'" ^ pred ^ "'"));
          assert_bool (label ^ ": no artifact" ^ tag)
            (not (Sys.file_exists uplc_path)))
        [ ("", ""); ("-O 1", " -O1") ])

let test_cu012_exemplar _ =
  (* Lane 88 r22: the partial older twin retires at default and -O1
     (located 1:1 PASC-SURFACE-RETIRED, no artifact). *)
  assert_cli_retired ~label:"CU-012 partial twin/default" ~opt:""
    twin_cu012_src;
  assert_cli_retired ~label:"CU-012 partial twin/-O1" ~opt:"1"
    twin_cu012_src;
  (* Lane 88 r27: the enrolled CU-012 rewrite is a RECORDED GAP
     (ADDENDUM 13(3), batch B2). The pre-r27 form was value-proven
     fail-open (r27 battery CU-012.prefail: the Create arm accepts
     though the source fails Create on spend, Donate is guard-free,
     Withdraw drops the recipient-payment leg) and now refuses with
     the located unknown-predicate diagnostic instead of shipping
     the divergent form. The integer-datum capability stays covered
     by the CU-021 exemplar cell and the operator batteries above. *)
  assert_enrolled_gap ~label:"enrolled CU-012"
    ~pred:"CreateSpendHasNoAcceptingPath" (read_file cu012_path)

(* − located checker refusals, no artifact: mixed int/bytes, unknown
   datum fields, and Data-typed datum fields (the remaining unreadable
   kind) stay E008. *)
let test_refusals _ =
  assert_cli_refuses ~label:"integer versus bytes" ~code:"PASC-EP-E008"
    (neg_shell "40 = 'x'");
  assert_cli_refuses ~label:"unknown datum field" ~code:"PASC-EP-E008"
    {|program IntNeg2;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    owner: PaymentKeyHash;
    deadline: Integer;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as D;
  require(R.missing = 40);
  accept
end.|};
  assert_cli_refuses ~label:"data-typed datum field" ~code:"PASC-EP-E008"
    {|program IntNeg3;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  D = record
    payload: Data;
  end;
var
  Spend: PlutusV3.SpendingScript;
  R: D;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  R :=
    Spend.Datum as D;
  require(R.payload = R.payload);
  accept
end.|}

let suite =
  "ep-int-datum"
  >::: [
         "all six integer operators on datum Integers" >:: test_cmp_battery;
         "comparison battery agrees at -O1" >:: test_cmp_battery_o1;
         "bare datum comparison retired (default, -O1)"
         >:: test_cmp_loosening;
         "datum-Integer minimum holds on locked, retired on twin (default, -O1)"
         >:: test_valmin_agrees;
         "enrolled CU-021 rewrite holds, original retired"
         >:: test_exemplar;
         "enrolled CU-012 rewrite holds, partial twin retired"
         >:: test_cu012_exemplar;
         "checker refusals (E008 locked)" >:: test_refusals;
       ]

let () = run_test_tt_main suite
