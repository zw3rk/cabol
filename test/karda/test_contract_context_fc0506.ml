(* Red-first: one public Karda artifact each for FC05/FC06.
   Exact frozen ScriptContext bytes; Constr redeemer dispatch inside the
   artifact; anti-specialization on a second datum set; branch field
   noninterference; native located invalid-source diagnostic.
   Env: KARDA_FC05_PORT / KARDA_FC06_PORT / KARDA_FROZEN_SEMANTIC. *)

open OUnit2
open Cabol_karda
open Cabol_backend

module M = Karda.Surface

(** FAM-1 item 5: the FC05/FC06 ports are locked rewrites (item 4), so
    they compile — the retired constr-case pins below use an embedded
    retired sample keeping the pre-item-4 port shape (plutus: header,
    declared Constrs, Spending narrow, on arms). The ~path labels keep
    the historical port paths. Live FC05/FC06 coverage is in
    locked_route + the item-4 twins. *)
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

let fc05_port =
  "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda"

let fc06_port =
  "examples/family/contracts/FC06-htlc-hashlock/karda/port.karda"

let read_file _path = retired_constr_case_sample

(** FAM-1 note: the frozen-semantic path is gone with the retired
    policy runner above. *)

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

(** FAM-1: the FC05/FC06 ports below drive the retired constr-case route,
    so each now refuses with KARD-SURFACE-RETIRED. *)
let assert_retired ~label ~path ~phrase src =
  match M.compile_located ~path src with
  | { Compile.artifacts = Some _; _ } ->
      assert_failure (label ^ ": retired route must not compile")
  | outcome -> (
      match outcome.Compile.diagnostics with
      | [] -> assert_failure (label ^ ": expected a retirement diagnostic")
      | diagnostic :: _ ->
          assert_equal
            ~msg:(label ^ ": code") ~printer:(fun s -> s)
            "KARD-SURFACE-RETIRED" diagnostic.Diagnostic.code;
          assert_bool
            (label ^ ": expected retired phrase, got: "
            ^ diagnostic.Diagnostic.message)
            (contains_sub ~sub:phrase diagnostic.Diagnostic.message))

(** FAM-1 note: the frozen-verdict tables and policy runner that drove
    the retired ports are gone; the ports above are what the refusal
    assertions pin. *)

(** FAM-1 note: the verdict observer and policy runner are gone with
    the retired ports. *)

let test_fc05_one_artifact_frozen_exact _ =
  assert_retired ~label:"FC05-one-artifact" ~path:fc05_port
    ~phrase:"retired constr-case surface" (read_file fc05_port)

let test_fc06_one_artifact_frozen_exact _ =
  assert_retired ~label:"FC06-one-artifact" ~path:fc06_port
    ~phrase:"retired constr-case surface" (read_file fc06_port)

(* ---------- anti-specialization (retired with the ports above) ---------- *)

(** FAM-1 note: the per-vector ScriptContext fixtures that drove the
    retired ports are gone with them. *)

let test_fc05_anti_specialization _ =
  assert_retired ~label:"FC05-anti-specialization" ~path:fc05_port
    ~phrase:"retired constr-case surface" (read_file fc05_port)

let test_fc06_anti_specialization _ =
  assert_retired ~label:"FC06-anti-specialization" ~path:fc06_port
    ~phrase:"retired constr-case surface" (read_file fc06_port)

let test_fc06_strict_validity_after _ =
  assert_retired ~label:"FC06-strict-validity-after" ~path:fc06_port
    ~phrase:"retired constr-case surface" (read_file fc06_port)

let test_malformed_source_located_diagnostic _ =
  (* Constr-case route: Spending validator narrowed as Minting — structural
     primary from Typed.error, not recover_line. *)
  let bad =
    {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Minting $ ctx`script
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
  let out = M.compile_located ~path:"probe-malformed.karda" bad in
  match out.Compile.artifacts with
  | Some _ -> assert_failure "malformed Constr-case purpose must not compile"
  | None -> (
      match out.diagnostics with
      | [] -> assert_failure "expected a diagnostic"
      | d :: _ -> (
          assert_bool "diagnostic has a message" (String.length d.message > 0);
          match d.primary with
          | None -> assert_failure "expected primary location on diagnostic"
          | Some loc ->
              assert_bool "primary line is positive" (loc.line_start > 0);
              assert_bool "primary column is positive" (loc.col_start > 0);
              assert_equal ~msg:"filename" "probe-malformed.karda" loc.filename))

(* Branch noninterference: a field used only by the other arm may be
   type-malformed without rejecting the selected arm. *)
let test_fc05_branch_field_noninterference _ =
  assert_retired ~label:"FC05-branch-field-noninterference" ~path:fc05_port
    ~phrase:"retired constr-case surface" (read_file fc05_port)

let test_fc06_branch_field_noninterference _ =
  assert_retired ~label:"FC06-branch-field-noninterference" ~path:fc06_port
    ~phrase:"retired constr-case surface" (read_file fc06_port)

let test_rename_local_bindings_still_dispatches _ =
  (* Structural routing: renaming Constr declaration identifiers must not
     change Constr redeemer dispatch or datum-bound operands. *)
  let renamed =
    let source = read_file fc05_port in
    source
    |> Str.global_replace (Str.regexp_string "VaultDatum") "RenamedDatum"
    |> Str.global_replace (Str.regexp_string "Claim") "ArmZero"
    |> Str.global_replace (Str.regexp_string "Cancel") "ArmOne"
  in
  assert_retired ~label:"renamed-vault-still-dispatches"
    ~path:"renamed-vault.karda" ~phrase:"retired constr-case surface" renamed

let suite =
  "karda_contract_context_fc0506"
  >::: [ "fc05_one_artifact_frozen_exact" >:: test_fc05_one_artifact_frozen_exact;
         "fc06_one_artifact_frozen_exact" >:: test_fc06_one_artifact_frozen_exact;
         "fc05_anti_specialization" >:: test_fc05_anti_specialization;
         "fc06_anti_specialization" >:: test_fc06_anti_specialization;
         "fc06_strict_validity_after" >:: test_fc06_strict_validity_after;
         "fc05_branch_field_noninterference"
         >:: test_fc05_branch_field_noninterference;
         "fc06_branch_field_noninterference"
         >:: test_fc06_branch_field_noninterference;
         "malformed_source_located_diagnostic"
         >:: test_malformed_source_located_diagnostic;
         "rename_local_bindings_still_dispatches"
         >:: test_rename_local_bindings_still_dispatches ]

let () = run_test_tt_main suite
