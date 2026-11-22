(* Review-blocker regressions for Karda Constr-case (53436eecc follow-up).
   FAM-1 item 5: the FC05/FC06 ports are locked rewrites (item 4), so the
   retired constr-case pins below use an embedded retired sample keeping
   the pre-item-4 port shape (plutus: header, VaultDatum + Claim/Cancel
   decls, Spending narrow, on arms). The ~path labels keep the historical
   port paths. Live constr-dispatch coverage is in locked_route. *)

open OUnit2
open Cabol_karda
open Cabol_backend

module M = Karda.Surface
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let retired_constr_case_sample =
  {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  ok: 1 = 1
  require["x"] ok
on Cancel:
  ok: 1 = 1
  require["y"] ok
other: reject "nope"
|}

let read_file _path = retired_constr_case_sample

let fc05_port =
  "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda"

let fc06_port =
  "examples/family/contracts/FC06-htlc-hashlock/karda/port.karda"

let compile_source ~path src = M.compile_located ~path src

let assert_no_artifact ~msg out =
  match out.Compile.artifacts with
  | Some _ -> assert_failure (msg ^ ": unexpectedly produced an artifact")
  | None -> (
      match out.diagnostics with
      | [] -> assert_failure (msg ^ ": expected a diagnostic")
      | d :: _ -> d)

let contains ~sub s =
  let n = String.length s and m = String.length sub in
  let rec scan i = i + m <= n && (String.sub s i m = sub || scan (i + 1)) in
  m = 0 || scan 0

(** FAM-1: every non-locked route is retired. A retired source produces no
    artifact; the outcome carries the located KARD-SURFACE-RETIRED refusal
    naming the retired shape and the locked forward surface. *)
let assert_retired ?shape ~path src =
  if !Surface.retirement_enabled then (

    let out = compile_source ~path src in
    match out.Compile.artifacts with
    | Some _ ->
        assert_failure (path ^ ": retired source unexpectedly produced an artifact")
    | None ->
        let d =
          assert_no_artifact ~msg:(path ^ ": retired source must be refused") out
        in
        assert_equal ~msg:"retirement code" ~printer:(fun s -> s)
          "KARD-SURFACE-RETIRED" d.code;
        (match shape with
        | None -> ()
        | Some phrase ->
            assert_bool
              ("retirement names the retired shape (" ^ phrase ^ "): " ^ d.message)
              (contains ~sub:phrase d.message))
  ) else (

    (* Retirement OFF: the older route runs as on main — it compiles, or
       refuses with its own legacy diagnostic, but never retires. Callers
       with main counterparts pin the exact legacy behaviour in their own
       OFF branches; this generic pin covers the lane-new callers. *)
    (let out = compile_source ~path src in
     if List.exists
          (fun d -> d.Diagnostic.code = "KARD-SURFACE-RETIRED")
          out.Compile.diagnostics then
       assert_failure
         (path ^ ": older route must not retire with retirement OFF, got: "
          ^ String.concat "; "
              (List.map Diagnostic.to_string out.Compile.diagnostics))))

let data_i n = U.I (Z.of_int n)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let pkh_string label =
  let raw =
    Digestif.SHA256.to_raw_string (Digestif.SHA256.digest_string label)
  in
  String.sub raw 0 28

let just_datum datum = data_constr P.Maybe.just_tag [ datum ]

let spending_script_info datum =
  data_constr P.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext Constr"

let with_outputs outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let fields =
        List.mapi
          (fun index field ->
            if index = P.TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext with 16-field TxInfo"

let ctx ~redeemer ~datum ~outputs ~signatories ~lower =
  let base =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      ~validity_lower:lower
      (Cabol_kernel.Sc_fixture.Spending
         { tx_id = "review-tx";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = lower;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "" })
  in
  base
  |> with_outputs outputs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info datum)

let assert_reject ~msg arts c =
  assert_bool msg
    (Eval_reference.is_failure
       (Eval_reference.evaluate_validator_with_data arts c))

(* ---------- 1. strict > vs >= ---------- *)

let read_file_base path = In_channel.with_open_text path In_channel.input_all

let port_path env_var rel =
  match Sys.getenv_opt env_var with
  | Some path when Sys.file_exists path -> path
  | _ ->
      let from_cwd = Filename.concat (Sys.getcwd ()) rel in
      if Sys.file_exists from_cwd then from_cwd
      else
        Filename.concat
          (Filename.dirname Sys.argv.(0))
          (Filename.concat "../../../../" rel)

let fc06_port_base =
  port_path "KARDA_FC06_PORT"
    "examples/family/contracts/FC06-htlc-hashlock/karda/port.karda"

let compile_path path =
  let source = read_file_base path in
  let out = compile_source ~path source in
  match out.Compile.artifacts with
  | None ->
      assert_failure
        (Printf.sprintf "%s: no artifact: %s" path
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))
  | Some arts -> (arts, source)

let assert_accept ~msg arts c =
  assert_bool msg
    (Eval_reference.is_unit_success
       (Eval_reference.evaluate_validator_with_data arts c))

let fc06_refund_ctx ~deadline ~lower =
  let seller = pkh_string "strict-seller" in
  let buyer = pkh_string "strict-buyer" in
  let preimage = Bytes.of_string "strict-preimage" in
  let hashlock = Cabol_common.Sha256.sha256_bytes preimage in
  let datum =
    data_constr 0
      [ U.B (Bytes.of_string seller); U.B (Bytes.of_string buyer);
        U.B hashlock; data_i deadline ]
  in
  ctx ~redeemer:(data_constr 1 []) ~datum ~outputs:[]
    ~signatories:[ seller ] ~lower

let test_strict_gt_rejects_equality _ =
  (* FAM-1 rule 4 (lane 90 r20): the forward assertions below run in both
     states against the real locked FC06 port; the retirement diagnostic
     on the retired sample is an additional check when the switch is ON. *)
  (let arts, _ = compile_path fc06_port_base in
   let deadline = 9_000 in
   assert_reject ~msg:"> must reject validity.lower == deadline" arts
     (fc06_refund_ctx ~deadline ~lower:deadline);
   assert_accept ~msg:"> must accept deadline+1" arts
     (fc06_refund_ctx ~deadline ~lower:(deadline + 1))
  );
  if !Surface.retirement_enabled then
    assert_retired ~shape:"constr-case surface" ~path:fc06_port
      (read_file fc06_port)


let fc05_port_base =
  port_path "KARDA_FC05_PORT"
    "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda"

let test_ge_accepts_equality _ =
  (* FAM-1 rule 4 (lane 90 r20): the forward assertions below run in both
     states against the real locked FC05 port; the retirement diagnostic
     on the retired sample is an additional check when the switch is ON. *)
  (let arts, _ = compile_path fc05_port_base in
   let ben = pkh_string "ge-ben" in
   let cust = pkh_string "ge-cust" in
   let datum =
     data_constr 0
       [ U.B (Bytes.of_string ben); U.B (Bytes.of_string cust); data_i 5000;
         data_i 40 ]
   in
   assert_accept ~msg:">= accepts equality at deadline" arts
     (ctx ~redeemer:(data_constr 0 []) ~datum
        ~outputs:
          [ Cabol_kernel.Sc_fixture.data_teaching_txout ~address:ben ~lovelace:40
              () ]
        ~signatories:[ ben ] ~lower:5000)
  );
  if !Surface.retirement_enabled then
    assert_retired ~shape:"constr-case surface" ~path:fc05_port
      (read_file fc05_port)


let test_script_argument_cannot_weaken_gt _ =
  (* Script_argument route: Syntax.Greater_than is currently lowered as
     validity_starts_at_or_after (>=). Equality at the deadline must not
     accept; refuse or keep strict >. *)
  let src =
    {|plutus: v3
purpose: spending
datum: [beneficiary: PaymentKeyHash; deadline: PosixTime]
redeemer: _

signed:   datum`beneficiary in tx`signatories
unlocked: tx`validity`from > datum`deadline
require["vesting"] signed & unlocked
|}
  in
  let out = compile_source ~path:"sa-gt.karda" src in
  match out.Compile.artifacts with
  | None ->
      assert_bool "diagnostic present when > cannot be lowered strictly"
        (out.diagnostics <> [])
  | Some arts ->
      let ben = pkh_string "sa-ben" in
      let deadline = 1000 in
      let datum =
        data_constr 0 [ U.B (Bytes.of_string ben); data_i deadline ]
      in
      assert_reject ~msg:"Script_argument > must reject equality (not >=)"
        arts
        (ctx ~redeemer:(data_constr 0 []) ~datum ~outputs:[]
           ~signatories:[ ben ] ~lower:deadline)

(* ---------- 2. well-typed arbitrary equality refused ---------- *)

let test_arbitrary_equality_refused _ =
  (* Same-type datum fields so Typed/Narrowing accept the conjunct; the old
     Equality_each fallback Ok () drops it and still emits an artifact. *)
  let src =
    {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  unlocked: ctx`tx`validity`from >= d`deadline
  credentials: credential' ctx`tx`outputs`address
  matches: credentials = d`beneficiary
  selected: ctx`tx`outputs`value where matches
  paid: +/ selected
  paid_lovelace: lovelace' paid
  paid_ok: paid_lovelace >= d`minimum
  decoy: d`beneficiary = d`custodian
  ok: signed & unlocked & paid_ok & decoy
  require["claim"] ok
on Cancel:
  signed: d`custodian in ctx`tx`signatories
  require["cancel"] signed
other: reject "unknown"
|}
  in
  let out = compile_source ~path:"arb-eq.karda" src in
  let _ = assert_no_artifact ~msg:"well-typed arbitrary equality" out in
  ()

(* ---------- 3. paid dependency / unused decoy mask ---------- *)

let test_decoy_paid_refused _ =
  (* Unused address/credential mask equals datum beneficiary (so the old
     global find_paid_beneficiary scan fires), but the threshold sums the
     unfiltered outputs.value. Hardening must require the filtered sum. *)
  let src =
    {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  unlocked: ctx`tx`validity`from >= d`deadline
  credentials: credential' ctx`tx`outputs`address
  matches: credentials = d`beneficiary
  selected: ctx`tx`outputs`value where matches
  paid: +/ ctx`tx`outputs`value
  paid_lovelace: lovelace' paid
  paid_ok: paid_lovelace >= d`minimum
  ok: signed & unlocked & paid_ok
  require["claim"] ok
on Cancel:
  signed: d`custodian in ctx`tx`signatories
  require["cancel"] signed
other: reject "unknown"
|}
  in
  let out = compile_source ~path:"decoy-paid.karda" src in
  let _ = assert_no_artifact ~msg:"unfiltered paid sum with unused decoy mask" out in
  ()

(* ---------- 4. exact paths ---------- *)

let test_suffix_signatories_unreachable_after_typecheck _ =
  if !Surface.retirement_enabled then (

    (* Ledger_v3 exposes exactly one PubKeyHash list field named `signatories`
       (TxInfo). After Narrowing path resolve, the only type-valid haystack
       ending in that name is `<arg>`tx`signatories` — already the exact
       canonical path. No public-syntax look-alike reaches Constr_case's
       path_ends_with matcher, so the suffix weakness is unreachable after
       typecheck for signatories. The `from` case below exercises the same
       helper via a same-typed datum field. *)
    let src =
      {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in d`signatories
  require["claim"] signed
on Cancel:
  signed: d`custodian in ctx`tx`signatories
  require["cancel"] signed
other: reject "unknown"
|}
    in
    assert_retired ~shape:"constr-case surface"
      ~path:"suffix-sig-unreachable.karda" src
  ) else (

    (* Ledger_v3 exposes exactly one PubKeyHash list field named `signatories`
       (TxInfo). After Narrowing path resolve, the only type-valid haystack
       ending in that name is `<arg>`tx`signatories` — already the exact
       canonical path. No public-syntax look-alike reaches Constr_case's
       path_ends_with matcher, so the suffix weakness is unreachable after
       typecheck for signatories. The `from` case below exercises the same
       helper via a same-typed datum field. *)
    let src =
      {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in d`signatories
  require["claim"] signed
on Cancel:
  signed: d`custodian in ctx`tx`signatories
  require["cancel"] signed
other: reject "unknown"
|}
    in
    let out = compile_source ~path:"suffix-sig-unreachable.karda" src in
    let d = assert_no_artifact ~msg:"undeclared d`signatories fails before matcher" out in
    assert_bool "refused before Constr-case suffix match (path/type)"
      (d.code = "KARD-E2613" || d.code = "KARD-E2612" || d.code = "KARD-E2626")
  )


let test_suffix_from_refused _ =
  (* Same-typed datum field `from` so path resolve succeeds; path_ends_with
     "from" then treats d`from as ctx.tx.validity.from. *)
  let src =
    {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; from: PosixTime; deadline: PosixTime]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  unlocked: d`from >= d`deadline
  ok: signed & unlocked
  require["claim"] ok
on Cancel:
  signed: d`custodian in ctx`tx`signatories
  require["cancel"] signed
other: reject "unknown"
|}
  in
  let out = compile_source ~path:"suffix-from.karda" src in
  let _ = assert_no_artifact ~msg:"suffix validity.from via datum field" out in
  ()

(* ---------- 5. hash operands ---------- *)

let test_hash_redeemer_digest_refused _ =
  (* Both sides Constr/redeemer fields: sha256' preimage = fake_digest.
     Old resolve accepts any dig_leaf (digest need not be Datum_field) and
     still emits an artifact. Hardening must refuse with no artifact. *)
  let src =
    {|plutus: v3
ctx: ScriptContext
HtlcDatum: [seller: PaymentKeyHash; buyer: PaymentKeyHash; hashlock: ByteString; deadline: PosixTime]
Claim: Constr 0 [preimage: ByteString; fake_digest: ByteString]
Refund: Constr 1 []

s: Spending $ ctx`script
d: HtlcDatum $ s`datum

on Claim:
  digest_ok: sha256' preimage = fake_digest
  signed: d`buyer in ctx`tx`signatories
  ok: digest_ok & signed
  require["claim"] ok
on Refund:
  unlocked: ctx`tx`validity`from > d`deadline
  signed: d`seller in ctx`tx`signatories
  ok: unlocked & signed
  require["refund"] ok
other: reject "unknown"
|}
  in
  let out = compile_source ~path:"hash-redeemer-digest.karda" src in
  let _ = assert_no_artifact ~msg:"redeemer digest pairing" out in
  ()

(* ---------- 6. parser fail-closed + exact spans ---------- *)

(* Absolute source lines (Narrowing blanks header lines but keeps numbering).
   Policy: text after `on <Name>:` points at the junk token (line 10, col 11
   for `on Claim: junk`), not the `on` keyword.

   Layout (no duplicate Spending / datum lines):
     1 plutus  2 ctx  3 VaultDatum  4 Claim  5 Cancel  6 blank
     7 s: Spending  8 d: VaultDatum  9 blank  10 on Claim: junk *)
let assert_diag ~code ~origin ~message ~line ~col ~end_line ~end_col ~filename
    (d : Diagnostic.t) =
  assert_equal ~msg:"diagnostic code" ~printer:(fun s -> s) code d.code;
  assert_equal ~msg:"diagnostic origin" origin d.origin;
  assert_equal ~msg:"diagnostic message" ~printer:(fun s -> s) message d.message;
  match d.primary with
  | None -> assert_failure "expected primary location"
  | Some loc ->
      assert_equal ~msg:"filename" ~printer:(fun s -> s) filename loc.filename;
      assert_equal ~msg:"line" ~printer:string_of_int line loc.line_start;
      assert_equal ~msg:"column" ~printer:string_of_int col loc.col_start;
      assert_equal ~msg:"end line" ~printer:string_of_int end_line loc.line_end;
      assert_equal ~msg:"end column" ~printer:string_of_int end_col loc.col_end

let test_trailing_after_on_colon_refused _ =
  if !Surface.retirement_enabled then (

    let src =
      "plutus: v3\n"
      ^ "ctx: ScriptContext\n"
      ^ "VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]\n"
      ^ "Claim: Constr 0 []\n"
      ^ "Cancel: Constr 1 []\n"
      ^ "\n"
      ^ "s: Spending $ ctx`script\n"
      ^ "d: VaultDatum $ s`datum\n"
      ^ "\n"
      ^ "on Claim: junk\n"
      ^ "  signed: d`beneficiary in ctx`tx`signatories\n"
      ^ "  require[\"claim\"] signed\n"
      ^ "on Cancel:\n"
      ^ "  signed: d`custodian in ctx`tx`signatories\n"
      ^ "  require[\"cancel\"] signed\n"
      ^ "other: reject \"unknown\"\n"
    in
    assert_equal ~msg:"on-junk layout: junk on line 10"
      ~printer:string_of_int 10
      (match List.find_mapi
         (fun i line -> if String.equal line "on Claim: junk" then Some (i + 1) else None)
         (String.split_on_char '\n' src)
       with
       | Some n -> n
       | None -> assert_failure "missing on Claim: junk line");
    assert_equal ~msg:"junk column" ~printer:string_of_int 11
      (String.index "on Claim: junk" 'j' + 1);
    assert_retired ~shape:"constr-case surface" ~path:"on-junk.karda" src
  ) else (

    let src =
      "plutus: v3\n"
      ^ "ctx: ScriptContext\n"
      ^ "VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]\n"
      ^ "Claim: Constr 0 []\n"
      ^ "Cancel: Constr 1 []\n"
      ^ "\n"
      ^ "s: Spending $ ctx`script\n"
      ^ "d: VaultDatum $ s`datum\n"
      ^ "\n"
      ^ "on Claim: junk\n"
      ^ "  signed: d`beneficiary in ctx`tx`signatories\n"
      ^ "  require[\"claim\"] signed\n"
      ^ "on Cancel:\n"
      ^ "  signed: d`custodian in ctx`tx`signatories\n"
      ^ "  require[\"cancel\"] signed\n"
      ^ "other: reject \"unknown\"\n"
    in
    assert_equal ~msg:"on-junk layout: junk on line 10"
      ~printer:string_of_int 10
      (match List.find_mapi
         (fun i line -> if String.equal line "on Claim: junk" then Some (i + 1) else None)
         (String.split_on_char '\n' src)
       with
       | Some n -> n
       | None -> assert_failure "missing on Claim: junk line");
    assert_equal ~msg:"junk column" ~printer:string_of_int 11
      (String.index "on Claim: junk" 'j' + 1);
    let out = compile_source ~path:"on-junk.karda" src in
    let d = assert_no_artifact ~msg:"text after on colon" out in
    assert_diag ~code:"KARD-E2626" ~origin:Diagnostic.Parser
      ~message:"no text is allowed after `on <ConstrName>:`"
      ~line:10 ~col:11 ~end_line:10 ~end_col:15 ~filename:"on-junk.karda" d
  )


let test_trailing_after_other_refused _ =
  if !Surface.retirement_enabled then (

    let src =
      {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  require["claim"] signed
on Cancel:
  signed: d`custodian in ctx`tx`signatories
  require["cancel"] signed
other: reject "unknown"
extra: 1
|}
    in
    assert_retired ~shape:"constr-case surface" ~path:"other-trail.karda" src
  ) else (

    let src =
      {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  require["claim"] signed
on Cancel:
  signed: d`custodian in ctx`tx`signatories
  require["cancel"] signed
other: reject "unknown"
extra: 1
|}
    in
    let out = compile_source ~path:"other-trail.karda" src in
    let d = assert_no_artifact ~msg:"content after other:" out in
    (* Absolute layout: `other:` is line 16; first significant trailer `extra: 1`
       is line 17 (not 18 — there is no blank line between them). *)
    assert_diag ~code:"KARD-E2626" ~origin:Diagnostic.Parser
      ~message:"no significant content is allowed after `other: reject \"...\"`"
      ~line:17 ~col:1 ~end_line:17 ~end_col:9 ~filename:"other-trail.karda" d
  )


let test_blank_comment_padding_preserves_span _ =
  if !Surface.retirement_enabled then (

    (* Blank + comment inside Claim arm; decoy equality on absolute line 14.
       Well-typed same-type decoy so refusal is Equality_each, not units. *)
    let src =
      {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories

  % comment inside arm
  decoy: d`beneficiary = d`custodian
  ok: signed & decoy
  require["claim"] ok
on Cancel:
  signed: d`custodian in ctx`tx`signatories
  require["cancel"] signed
other: reject "unknown"
|}
    in
    assert_retired ~shape:"constr-case surface" ~path:"pad-span.karda" src

  (* ---------- 7. rename arm-local bindings; identical artifact bytes ---------- *)

  (* Same-length renames, applied longest-first so substrings do not collide.
     Line layout must match the FC05 port byte-for-byte except binding idents. *)
  ) else (

    (* Blank + comment inside Claim arm; decoy equality on absolute line 14.
       Well-typed same-type decoy so refusal is Equality_each, not units. *)
    let src =
      {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories

  % comment inside arm
  decoy: d`beneficiary = d`custodian
  ok: signed & decoy
  require["claim"] ok
on Cancel:
  signed: d`custodian in ctx`tx`signatories
  require["cancel"] signed
other: reject "unknown"
|}
    in
    let out = compile_source ~path:"pad-span.karda" src in
    let d = assert_no_artifact ~msg:"unsupported equality with padded spans" out in
    (* Policy: point at the equality expression (`d`beneficiary…`), which begins
       at column 10 after `  decoy: `, not at the binding name (column 3). *)
    assert_diag ~code:"KARD-E2626" ~origin:Diagnostic.Typing
      ~message:
        "unsupported equality conjunct in Constr arm (only sha256 preimage = datum digest is lowered)"
      ~line:14 ~col:10 ~end_line:14 ~end_col:37 ~filename:"pad-span.karda" d

  (* ---------- 7. rename arm-local bindings; identical artifact bytes ---------- *)

  (* Same-length renames, applied longest-first so substrings do not collide.
     Line layout must match the FC05 port byte-for-byte except binding idents. *)
  )

let rename_fc05_arm_locals source =
  let is_ident_char c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '_'
  in
  let replace_token old_name new_name text =
    assert (String.length old_name = String.length new_name);
    let n = String.length text in
    let old_len = String.length old_name in
    let buf = Buffer.create n in
    let i = ref 0 in
    while !i < n do
      if
        !i + old_len <= n
        && String.sub text !i old_len = old_name
        && (!i = 0 || not (is_ident_char text.[!i - 1]))
        && (!i + old_len = n || not (is_ident_char text.[!i + old_len]))
      then begin
        Buffer.add_string buf new_name;
        i := !i + old_len
      end
      else begin
        Buffer.add_char buf text.[!i];
        incr i
      end
    done;
    Buffer.contents buf
  in
  source
  (* longest first *)
  |> replace_token "paid_lovelace" "lovelace_paid"
  |> replace_token "credentials" "auth_hashes"
  |> replace_token "unlocked" "time_ok_"
  |> replace_token "selected" "filtered"
  |> replace_token "paid_ok" "pay_min"
  |> replace_token "matches" "pairing"
  |> replace_token "signed" "sig_ok"
  |> replace_token "paid" "bag_"
  |> replace_token "ok" "go"

let assert_artifact_identity ~msg (a : Backend_artifacts.t)
    (b : Backend_artifacts.t) =
  assert_equal ~msg:(msg ^ " uplc_text") ~printer:(fun s -> s) a.uplc_text
    b.uplc_text;
  assert_equal ~msg:(msg ^ " uplc_compact_text") a.uplc_compact_text
    b.uplc_compact_text;
  assert_equal ~msg:(msg ^ " source_map_v3") a.source_map_v3 b.source_map_v3;
  assert_equal ~msg:(msg ^ " build_fingerprint") ~printer:(fun s -> s)
    a.build_fingerprint b.build_fingerprint;
  assert_equal ~msg:(msg ^ " residual_mode") a.residual_mode b.residual_mode

(* ---------- 1. strict > vs >= ---------- *)

let test_rename_arm_locals_identical_bytes _ =
  (* FAM-1 rule 4 (lane 90 r20): the forward renaming/artifact-identity
     assertions below run in both states against the real locked FC05
     port; the retirement diagnostics on the retired sample are
     additional checks when the switch is ON. *)
  (* Same synthetic path for both compiles so source_map_v3 filename/locs
     are comparable; layout preserved via same-length token renames. *)
  (let path = "rename-identity.karda" in
   let original_src = read_file_base fc05_port_base in
   let renamed_src = rename_fc05_arm_locals original_src in
   assert_bool "rename changed the source" (original_src <> renamed_src);
   assert_equal ~msg:"identical line count after rename" ~printer:string_of_int
     (List.length (String.split_on_char '\n' original_src))
     (List.length (String.split_on_char '\n' renamed_src)) in
   let original =
     match (compile_source ~path original_src).Compile.artifacts with
     | None -> assert_failure "original FC05 must compile under synthetic path"
     | Some a -> a
   in
   let renamed =
     match (compile_source ~path renamed_src).Compile.artifacts with
     | None ->
         assert_failure
           (Printf.sprintf "renamed locals must compile: %s"
              (String.concat "; "
                 (List.map Diagnostic.to_string
                    (compile_source ~path renamed_src).diagnostics)))
     | Some a -> a
   in
   assert_artifact_identity ~msg:"arm-local rename" original renamed
  );
  (* ---------- 8. negative coverage: tags / arms / fields ---------- *)
  if !Surface.retirement_enabled then (
    (* Same synthetic path for both compiles; layout preserved via same-length
       token renames. *)
    let path = "rename-identity.karda" in
    let original_src = read_file fc05_port in
    let renamed_src = rename_fc05_arm_locals original_src in
    assert_bool "rename changed the source" (original_src <> renamed_src);
    assert_equal ~msg:"identical line count after rename" ~printer:string_of_int
      (List.length (String.split_on_char '\n' original_src))
      (List.length (String.split_on_char '\n' renamed_src));
    assert_retired ~shape:"constr-case surface" ~path original_src;
    assert_retired ~shape:"constr-case surface" ~path renamed_src
  )


let test_duplicate_constr_tag_refused _ =
  let src =
    {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 0 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  require["claim"] signed
on Cancel:
  signed: d`custodian in ctx`tx`signatories
  require["cancel"] signed
other: reject "unknown"
|}
  in
  let out = compile_source ~path:"dup-tag.karda" src in
  let _ = assert_no_artifact ~msg:"duplicate Constr tag" out in
  ()

let test_missing_arm_refused _ =
  if !Surface.retirement_enabled then (

    let src =
      {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  require["claim"] signed
other: reject "unknown"
|}
    in
    assert_retired ~shape:"constr-case surface" ~path:"missing-arm.karda" src
  ) else (

    let src =
      {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  require["claim"] signed
other: reject "unknown"
|}
    in
    let out = compile_source ~path:"missing-arm.karda" src in
    let d = assert_no_artifact ~msg:"missing Cancel arm" out in
    assert_diag ~code:"KARD-E2626" ~origin:Diagnostic.Typing
      ~message:"declared Constr `Cancel` has no `on` arm"
      ~line:5 ~col:1 ~end_line:5 ~end_col:1 ~filename:"missing-arm.karda" d
  )


let test_duplicate_arm_refused _ =
  if !Surface.retirement_enabled then (

    let src =
      {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  require["claim"] signed
on Cancel:
  signed: d`custodian in ctx`tx`signatories
  require["cancel"] signed
on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  require["claim2"] signed
other: reject "unknown"
|}
    in
    assert_retired ~shape:"constr-case surface" ~path:"dup-arm.karda" src
  ) else (

    let src =
      {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  require["claim"] signed
on Cancel:
  signed: d`custodian in ctx`tx`signatories
  require["cancel"] signed
on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  require["claim2"] signed
other: reject "unknown"
|}
    in
    let out = compile_source ~path:"dup-arm.karda" src in
    let d = assert_no_artifact ~msg:"duplicate on Claim arm" out in
    assert_diag ~code:"KARD-E2603" ~origin:Diagnostic.Typing
      ~message:"duplicate `on Claim:` arm"
      ~line:19 ~col:1 ~end_line:19 ~end_col:1 ~filename:"dup-arm.karda" d
  )


let test_malformed_constr_fields_refused _ =
  let src =
    {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 [preimage]
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  require["claim"] signed
on Cancel:
  signed: d`custodian in ctx`tx`signatories
  require["cancel"] signed
other: reject "unknown"
|}
  in
  let out = compile_source ~path:"bad-fields.karda" src in
  let _ = assert_no_artifact ~msg:"malformed Constr fields" out in
  ()

(* Typed.check_program must refuse Syntax.Greater_than (KARD-E2511), never
   rewrite it as Checked_greater_equal. Constr-case still lowers `>` via
   Narrowing.typecheck_program + Validity_gt. *)
let test_typed_check_program_refuses_greater_than _ =
  let src = "unlocked: tx`validity`from > 1000\nrequire[\"x\"] unlocked\n" in
  match Syntax.parse src with
  | Error pe -> assert_failure (Syntax.string_of_parse_error pe)
  | Ok program -> (
      match Typed.check_program program with
      | Ok _ ->
          assert_failure
            "Typed.check_program must refuse `>`, not accept as greater-equal"
      | Error e ->
          assert_equal ~msg:"code" ~printer:(fun s -> s) "KARD-E2511" e.code;
          assert_equal ~msg:"line" ~printer:string_of_int 1
            e.span.Syntax.start_pos.Syntax.line;
          (* Span is the Greater_than expression, which begins at the left
             operand `tx`… (column 11 after `unlocked: `), not only the `>`
             glyph. *)
          assert_equal ~msg:"column of greater-than expression"
            ~printer:string_of_int 11 e.span.Syntax.start_pos.Syntax.column)

(* Arm body parse errors keep Syntax.parse spans (padding makes them absolute). *)
let test_malformed_arm_expression_located _ =
  if !Surface.retirement_enabled then (

    let src =
      "plutus: v3\n"
      ^ "ctx: ScriptContext\n"
      ^ "VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]\n"
      ^ "Claim: Constr 0 []\n"
      ^ "Cancel: Constr 1 []\n"
      ^ "\n"
      ^ "s: Spending $ ctx`script\n"
      ^ "d: VaultDatum $ s`datum\n"
      ^ "\n"
      ^ "on Claim:\n"
      ^ "  signed: !!!\n"
      ^ "  require[\"claim\"] signed\n"
      ^ "on Cancel:\n"
      ^ "  signed: d`custodian in ctx`tx`signatories\n"
      ^ "  require[\"cancel\"] signed\n"
      ^ "other: reject \"unknown\"\n"
    in
    assert_retired ~shape:"constr-case surface" ~path:"arm-parse.karda" src
  ) else (

    let src =
      "plutus: v3\n"
      ^ "ctx: ScriptContext\n"
      ^ "VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]\n"
      ^ "Claim: Constr 0 []\n"
      ^ "Cancel: Constr 1 []\n"
      ^ "\n"
      ^ "s: Spending $ ctx`script\n"
      ^ "d: VaultDatum $ s`datum\n"
      ^ "\n"
      ^ "on Claim:\n"
      ^ "  signed: !!!\n"
      ^ "  require[\"claim\"] signed\n"
      ^ "on Cancel:\n"
      ^ "  signed: d`custodian in ctx`tx`signatories\n"
      ^ "  require[\"cancel\"] signed\n"
      ^ "other: reject \"unknown\"\n"
    in
    let out = compile_source ~path:"arm-parse.karda" src in
    let d = assert_no_artifact ~msg:"malformed arm expression" out in
    assert_diag ~code:"KARD-E2626" ~origin:Diagnostic.Parser
      ~message:"unexpected character"
      ~line:11 ~col:11 ~end_line:11 ~end_col:14 ~filename:"arm-parse.karda" d
  )


let suite =
  "karda_constr_case_review"
  >::: [ "strict_gt_rejects_equality" >:: test_strict_gt_rejects_equality;
         "ge_accepts_equality" >:: test_ge_accepts_equality;
         "script_argument_cannot_weaken_gt"
         >:: test_script_argument_cannot_weaken_gt;
         "arbitrary_equality_refused" >:: test_arbitrary_equality_refused;
         "decoy_paid_refused" >:: test_decoy_paid_refused;
         "suffix_signatories_unreachable_after_typecheck"
         >:: test_suffix_signatories_unreachable_after_typecheck;
         "suffix_from_refused" >:: test_suffix_from_refused;
         "hash_redeemer_digest_refused" >:: test_hash_redeemer_digest_refused;
         "trailing_after_on_colon_refused"
         >:: test_trailing_after_on_colon_refused;
         "trailing_after_other_refused" >:: test_trailing_after_other_refused;
         "blank_comment_padding_preserves_span"
         >:: test_blank_comment_padding_preserves_span;
         "rename_arm_locals_identical_bytes"
         >:: test_rename_arm_locals_identical_bytes;
         "duplicate_constr_tag_refused" >:: test_duplicate_constr_tag_refused;
         "missing_arm_refused" >:: test_missing_arm_refused;
         "duplicate_arm_refused" >:: test_duplicate_arm_refused;
         "malformed_constr_fields_refused"
         >:: test_malformed_constr_fields_refused;
         "typed_check_program_refuses_greater_than"
         >:: test_typed_check_program_refuses_greater_than;
         "malformed_arm_expression_located"
         >:: test_malformed_arm_expression_located ]

let () = run_test_tt_main suite
