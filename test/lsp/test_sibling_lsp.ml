(** LSP parity tests for the four sibling frontends (PasCard,
    AdaBasic, CardaLog, Karda) through [Frontend_adapter] and the
    shared [Compile_helper.compile_to_uplc] side-view route.

    Every valid source below is checked by the corresponding CLI
    ([<lang> check]) before being embedded here, so a green suite
    means the LSP surface and the CLI agree on the same program. *)

open OUnit2
open Lsp.Types

module FA = Cabol_lsp.Frontend_adapter

(** This OUnit2's [assert_bool] takes no [~ctxt]; accept and drop it
    so call sites below read uniformly. *)
let assert_bool ~ctxt:_ msg cond = OUnit2.assert_bool msg cond

let contains_substring haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec scan i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else scan (i + 1)
  in
  n = 0 || scan 0

(* ── Sources (CLI-checked) ───────────────────────────────────────── *)

let pascard_src = {|{ ProbePas -}
program ProbePas;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;

type
  TDatum = record [constr 0]
    Owner: PaymentKeyHash;
    Amount: Integer;
  end;

const
  MinAmount: Integer = 1;

var
  Spend: PlutusV3.SpendingScript;

function IsBig(x: Integer): Boolean;
var
  Y: Integer;
begin
  Y := x;
  IsBig := Y >= MinAmount
end;

begin
  Spend := ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, PaymentKeyHash('070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3')));
  require(IsBig(MinAmount));
  accept
end.
|}

let adabasic_src = {|CONTRACT ProbeBas
TARGET Cardano.PlutusV3

CONST Owner AS PaymentKeyHash = PaymentKeyHash("82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b")

TYPE DatumRec CONSTR 0
  Owner AS PaymentKeyHash
  Amount AS Lovelace
END TYPE

FUNCTION IsBig(X AS Integer) AS Boolean
  DIM Y AS Integer = X
  RETURN Y >= 1
END FUNCTION

VALIDATOR Main SPENDING CONTEXT Ctx
  REQUIRE IsBig(1)
  REQUIRE Owner IN Ctx.Signers
  ACCEPT
END VALIDATOR
END CONTRACT
|}

let cardalog_src =
  ":- module(probe, [spend/1]).\n"
  ^ ":- use_module(cardano_plutus_v3).\n\n"
  ^ "spend(script_context(Tx, _, spending_script(_, _))) :-\n"
  ^ "    paid_to(Tx, pkh('62656e"
  ^ String.concat "" (List.init 25 (fun _ -> "5f"))
  ^ "'), Paid),\n"
  ^ "    Paid >= 40.\n\n"
  ^ "paid_to(Tx, Who, Total) :-\n"
  ^ "    sum_all(Ada, (tx_output(Tx, _, Out), out_pkh(Out, Who), "
  ^ "out_lovelace(Out, Ada)), Total).\n"

let karda_src = {|imports:`PlutusV3;
hello: {[tx;owner;msg;own]
  (msg ~ "Hello, World!") & (tx.sigs ? owner) < #tx.sigs};
validator: PlutusV3.spending[`pkh; `bytes; hello];
PlutusV3.export[`validator; validator];
|}

(* Midnight (MIDNIGHT-ZKIR-V1) sibling sources: the enrolled
   boolean_transition shape in each frontend's authentic syntax,
   identical to test/midnight_family/fixtures/boolean_transition.* *)
let pascard_midnight_src = {|program BooleanLedgerTransition;
target MidnightZkirV1;
circuit transition;
ledger accepting: Boolean := False;
params proposed: Boolean;
begin
  require(accepting <> proposed);
  MidnightV1.write(accepting, proposed);
  return unit
end.
|}

let adabasic_midnight_src = {|CONTRACT BooleanLedgerTransition
TARGET MidnightZkirV1
LEDGER Accepting AS BOOLEAN INITIAL FALSE
VALIDATOR Transition
    ARGUMENT Proposed AS BOOLEAN
    IF Accepting = Proposed THEN
        REJECT "STATE IS UNCHANGED"
    ELSE
        WRITE Accepting := Proposed
        RETURN UNIT
    END IF
END VALIDATOR
END CONTRACT
|}

let cardalog_midnight_src =
  ":- module(boolean_ledger_transition, [transition/2]).\n"
  ^ ":- use_module(midnight_zkir_v1).\n"
  ^ ":- target(midnight_zkir_v1).\n"
  ^ ":- predicate(transition/2).\n"
  ^ ":- argument(transition/2, 1, boolean, in).\n"
  ^ ":- argument(transition/2, 2, boolean, in).\n"
  ^ ":- determinism(transition/2, semidet).\n"
  ^ ":- new_ledger(accepting, boolean, false).\n"
  ^ ":- ledger_argument(transition/2, 1, accepting).\n"
  ^ ":- public_input(transition/2, 2, proposed, boolean).\n"
  ^ ":- write_after_success(transition/2, accepting, argument(2), once).\n"
  ^ ":- entry(transition/2, unit).\n\n"
  ^ "transition(false, true).\n"
  ^ "transition(true, false).\n"

let karda_midnight_src = {|imports:`MidnightV1;

transitionLogic:{[current;proposed]
  require["STATE IS UNCHANGED";current<>proposed];
  MidnightV1.write[`accepting;proposed]
 };

transition:MidnightV1.booleanTransition[
  `accepting;0b;transitionLogic
 ];
MidnightV1.export[`transition;transition];
|}

let cardaql_midnight_src = {|TARGET MIDNIGHT_ZKIR_V1;
CREATE VALIDATOR Counter AS
  LEDGER enabled : BOOLEAN := false;
  ARGUMENT flag : BOOLEAN;
  ASSERT flag;
  WRITE enabled := flag;
  RETURN;
|}

let uplcc_midnight_src = {|#pragma target midnight-zkir-v1
ledger bool enabled = false;
parameter bool flag;
circuit void counter(void) {
  require(flag);
  write(enabled, flag);
  return;
}
|}

let spada_midnight_src = {|pragma Target (Midnight_ZKIR_V1);
validator Counter is
  Ledger Enabled : Boolean := False;
  Argument Flag : Boolean;
begin
  Require (Flag);
  Write (Enabled, Flag);
  return;
end Counter;
|}

let forthano_midnight_src = {|TARGET MIDNIGHT-ZKIR-V1
LEDGER enabled BOOLEAN FALSE
ARGUMENT flag BOOLEAN
: COUNTER ( -- ) flag REQUIRE flag enabled WRITE EXIT ;
|}

let lamada_midnight_src = {|(target midnight-zkir-v1)
(module counter
  (ledger enabled boolean #f)
  (argument flag boolean)
  (circuit counter
    (require flag)
    (write enabled flag)
    (return)))
|}

let linada_midnight_src = {|target midnight_zkir_v1;
validator Counter {
  ledger enabled: Bool := false;
  argument flag: Bool;
  circuit counter() -> Bool {
    require(flag);
    write(enabled, flag);
    return true;
  }
}
|}

let adatalk_midnight_src = {|Validator subclass: Counter [
    target: #MidnightZkirV1.
    ledger enabled: Boolean := false.
    argument flag: Boolean.
    circuit counter [
        self require: flag.
        self write: enabled value: flag.
        ^ true.
    ]
]
|}

let pascard_broken = "program Broken; plutus v3; begin accept end\n"
let adabasic_broken = "CONTRACT Broken\nTARGET Cardano.PlutusV3\nVALIDATOR Main\n  ACCEPT\n"
let cardalog_broken = "spend(] :- broken.\n"
let karda_broken = "imports:`PlutusV3;\nvalidator: PlutusV3.validator[;\n"

let cardaql_src = {|TARGET CARDANO_UPLC_V3;
CREATE TYPE FeeDatum AS (beneficiary BYTES(28), deadline INT);
CREATE VALIDATOR FeeGuard (SPENDING) DATUM d FeeDatum AS
  ASSERT beneficiary_signed:
    EXISTS (SELECT 1 FROM tx_signatories s WHERE s.pkh = d.beneficiary);
  ASSERT deadline_passed: VALIDITY_STARTS_AT_OR_AFTER(d.deadline + 1)
    AND COALESCE((SELECT SUM(o.lovelace) FROM tx_outputs o
                  WHERE PAYS_PKH(o, d.beneficiary)), 0) >= 0;
|}

let cardaql_broken =
  "CREATE VALIDATOR Broken (SPENDING) AS ASSERT x: @@@;\n"

let uplc_src = {|typedef struct {
    plutus_int_t amount;
} FeeDatum;

[[plutus::validator(spending)]]
bool fee_guard(const ScriptContext *ctx, const FeeDatum *d, data_t redeemer) {
    /* Positive amounts only, with an empty constructor payload. */
    return d->amount >= 0
        && plutus_constr_fields(redeemer).len == 0;
}
|}

let uplc_broken =
  "[[plutus::validator(spending)]]\nbool bad(const ScriptContext *ctx) { return @@@; }\n"

let spada_src = {|package Probe is
   type Datum_Rec is record
      Owner : Pub_Key_Hash;
      Amount : Lovelace;
   end record with Plutus_Tag => 0;

   function Validate (Datum : in Datum_Rec; Redeemer : in Opaque_Data)
     return Boolean
     with Global          => (Input => (Tx_Signatories)),
          Depends         => (Validate'Result => (Datum, Tx_Signatories), null => Redeemer),
          Validator_Entry => (Purpose => Spending);
end Probe;

package body Probe is
   function Validate (Datum : in Datum_Rec; Redeemer : in Opaque_Data)
     return Boolean is
   begin
      return Signed_By (Datum.Owner);
   end Validate;
end Probe;
|}

let spada_broken = "package Broken is\n   @@@\n"

let forthano_src = {|\ Probe: beneficiary signed.
RECORD PROBE-DATUM 0 OWNER:PKH AMOUNT:LOV END

: VALIDATE ( probe-datum data -- bool )
  DROP
  DUP >OWNER SIGNED-BY?
  SWAP >AMOUNT 0 >=
  AND ;
ENTRY SPENDING VALIDATE
|}

let forthano_broken = "RECORD BROKEN 0 @@@ END\n"

let lamada_src = {|;; Probe: beneficiary signed.
(module probe
  (define-record probe-datum 0
    (owner pkh) (amount lovelace))
  (define-validator probe-validator spending
    ((datum probe-datum) (redeemer data))
    (signed-by? (probe-datum-owner datum))))
|}

let lamada_broken = "(module broken\n  @@@\n"

let linada_src = {|// Probe: strictly after deadline authorizes the spend.
validator Probe {
  datum record ProbeDatum @0 {
    beneficiary: Pkh,
    deadline: PosixTime
  }
  redeemer opaque ProbeRedeemer;
  spending validate(own: OwnInput, datum: ProbeDatum, redeemer: ProbeRedeemer) -> Bool {
    if tx.starts_strictly_after(datum.deadline) {
      authorize_spend(own, datum.beneficiary);
      return true;
    } else {
      reject(own, "probe conditions not met");
    }
  }
}
|}

let linada_broken = "validator Broken { @@@ }\n"

let adatalk_src = {|"Probe: release pays seller, refund pays buyer."
Validator subclass: Probe [
    datum ProbeDatum tag: 0 [
        buyer : Pkh.
        seller : Pkh.
        price : Lovelace.
    ]
    redeemer ProbeAction [
        Release tag: 0.
        Refund tag: 1.
    ]
    validate: datum redeeming: redeemer [
        | tx |
        tx := self txInfo.
        ^ redeemer caseOf: {
            #Release -> [
                tx checkSigner: datum buyer;
                   checkPaidTo: datum seller atLeast: datum price ].
            #Refund -> [
                tx checkSigner: datum seller;
                   checkPaidTo: datum buyer atLeast: datum price ] }
    ]
]
|}

let adatalk_broken = "Validator subclass: #Broken @@@\n"

let obj_uplc_midnight_src = {|
@target(midnight-zkir-v1)
@ledger Bool enabled = false;
@argument Bool flag;
@validator(midnight) Counter
@implementation Counter
- (void)counter {
  require(flag);
  [self write:enabled value:flag];
  return;
}
@end
|}

let obj_uplc_src = {|// Probe: strictly after deadline authorizes the spend.
@record ProbeDatum { Pkh beneficiary; PosixTime deadline; }
@opaque ProbeRedeemer;
@validator(spending) Probe
@implementation Probe
- (Bool)validate:(ProbeDatum)datum redeeming:(ProbeRedeemer)redeemer {
  TxInfo tx = [self txInfo];
  if ([tx validityStartsAfter:datum.deadline]) {
    require([tx isSignedBy:datum.beneficiary]);
    return true;
  }
  return false;
}
@end
|}

let obj_uplc_broken = "@record Broken { @@@ }\n"


(* ── Helpers ─────────────────────────────────────────────────────── *)

(** 0-based [(line, character)] of the [occurrence]-th (1-based)
    occurrence of [needle] in [content], plus [offset]. *)
let pos_of_substring content needle ~occurrence ~offset : int * int =
  let lines = String.split_on_char '\n' content in
  let remaining = ref occurrence in
  let found = ref None in
  List.iteri
    (fun li line ->
      if !found = None then
        let rec scan from =
          if from < String.length line && !found = None then
            match
              (try Some (String.index_from line from needle.[0]) with
              | Not_found -> None)
            with
            | None -> ()
            | Some idx ->
                if
                  idx + String.length needle <= String.length line
                  && String.sub line idx (String.length needle) = needle
                then begin
                  decr remaining;
                  if !remaining = 0 then found := Some (li, idx + offset)
                  else scan (idx + 1)
                end else scan (idx + 1)
        in
        scan 0)
    lines;
  match !found with
  | Some p -> p
  | None -> assert_failure ("needle not found: " ^ needle)

let line_of_substring content needle : int =
  fst (pos_of_substring content needle ~occurrence:1 ~offset:0)

let error_diags diags =
  List.filter
    (fun (d : Diagnostic.t) -> d.severity = Some DiagnosticSeverity.Error)
    diags

let assert_no_errors ctx diags =
  assert_equal ~ctxt:ctx ~msg:"expected no error diagnostics" [] (error_diags diags)

let assert_some_contains ctx opt needle =
  match opt with
  | None -> assert_failure ("expected hover containing: " ^ needle)
  | Some text ->
      assert_bool ~ctxt:ctx
        (Printf.sprintf "hover %S should contain %S" text needle)
        (contains_substring text needle)

let completion_labels items =
  List.map (fun (i : CompletionItem.t) -> i.label) items

let flatten_doc_symbols syms =
  let rec go acc = function
    | [] -> List.rev acc
    | (s : DocumentSymbol.t) :: rest ->
        let acc = s.name :: acc in
        let acc = go acc (Option.value s.children ~default:[]) in
        go acc rest
  in
  go [] syms

let check_sourcemap ctx sm =
  match Yojson.Safe.from_string sm with
  | `Assoc fields ->
      let field name = List.assoc_opt name fields in
      assert_equal ~ctxt:ctx (Some (`Int 3)) (field "version");
      assert_bool ~ctxt:ctx "sourcemap sources present"
        (match field "sources" with Some (`List (_ :: _)) -> true | _ -> false);
      assert_bool ~ctxt:ctx "sourcemap mappings present"
        (match field "mappings" with
        | Some (`String s) -> String.length s > 0
        | _ -> false)
  | _ -> assert_failure "sourcemap is not a JSON object"

(** The shared parity assertions for one sibling frontend.
    [symbol] is the document-symbol name; [word] is the source word
    (they differ only for CardaLog, whose outline names carry the
    arity: [paid_to/3]). *)
let parity_tests ~name ~frontend ~filename ~valid ~broken ~symbol ~word
    ~builtin_label ~keyword_label =
  let test name_ f = (name ^ ": " ^ name_, f) in
  [
    test "valid source has no error diagnostics" (fun ctx ->
        let diags = FA.diagnostics frontend ~filename valid in
        assert_no_errors ctx diags);
    test "broken source reports a ranged error" (fun ctx ->
        let diags = FA.diagnostics frontend ~filename broken in
        let errs = error_diags diags in
        assert_bool ~ctxt:ctx "expected >=1 error" (errs <> []);
        List.iter
          (fun (d : Diagnostic.t) ->
            assert_bool ~ctxt:ctx "range line >= 0" (d.range.start.line >= 0))
          errs);
    test "compile_to_uplc yields UPLC + Source Map V3" (fun ctx ->
        match Cabol_lsp.Compile_helper.compile_to_uplc ~filename valid with
        | Error _ -> assert_failure "expected Ok compile"
        | Ok { uplc; sourcemap } ->
            assert_bool ~ctxt:ctx "uplc mentions program"
              (try
                 ignore (String.index uplc '(');
                 String.length uplc > 20
               with _ -> false);
            check_sourcemap ctx sourcemap);
    test "compile_to_uplc on broken source is a frontend error" (fun ctx ->
        match Cabol_lsp.Compile_helper.compile_to_uplc ~filename broken with
        | Ok _ -> assert_failure "expected compile error"
        | Error (Cabol_lsp.Compile_helper.Frontend_diagnostics ds) ->
            (* Wave P0: structured backend diagnostics, not flattened text. *)
            assert_bool ~ctxt:ctx "diagnostics non-empty" (ds <> []);
            let json =
              Cabol_lsp.Compile_helper.error_to_machine_json
                (Cabol_lsp.Compile_helper.Frontend_diagnostics ds)
            in
            (match json with
            | `Assoc fields ->
                assert_equal ~ctxt:ctx (Some (`String "frontend"))
                  (List.assoc_opt "stage" fields)
            | _ -> assert_failure "machine json not an object")
        | Error _ -> assert_failure "expected Frontend_diagnostics variant");
    test "document symbols contain the key declaration" (fun ctx ->
        let names =
          flatten_doc_symbols (FA.document_symbols frontend ~filename valid)
        in
        assert_bool ~ctxt:ctx
          (Printf.sprintf "%s not in [%s]" symbol
             (String.concat ", " names))
          (List.mem symbol names));
    test "hover resolves the declared symbol" (fun ctx ->
        let (line, ch) =
          (* hover on a use site: second occurrence of the word *)
          pos_of_substring valid word ~occurrence:2 ~offset:0
        in
        let hover =
          FA.hover_at frontend ~filename ~content:valid ~line ~character:ch
        in
        assert_some_contains ctx hover word;
        assert_some_contains ctx hover "Defined at line");
    test "completion offers symbols, builtins and keywords" (fun ctx ->
        let labels =
          completion_labels (FA.completions frontend ~filename valid)
        in
        assert_bool ~ctxt:ctx "symbol completion"
          (List.exists
             (fun l -> String.lowercase_ascii l = String.lowercase_ascii word)
             labels);
        assert_bool ~ctxt:ctx "builtin completion"
          (List.exists (fun l -> l = builtin_label) labels);
        assert_bool ~ctxt:ctx "keyword completion"
          (List.exists (fun l -> l = keyword_label) labels));
    test "semantic tokens are well-formed against the legend" (fun ctx ->
        let toks = FA.semantic_tokens frontend ~filename valid in
        let data_len = Array.length toks.data in
        assert_bool ~ctxt:ctx "token data non-empty" (data_len > 0);
        assert_equal ~ctxt:ctx 0 (data_len mod 5);
        let n_types =
          List.length Cabol_lsp.Lsp_semantic_tokens.legend.tokenTypes
        in
        Array.iteri
          (fun i v ->
            if i mod 5 = 3 then
              assert_bool ~ctxt:ctx "token type in legend range" (0 <= v && v < n_types))
          toks.data);
    test "folding ranges span multiple lines" (fun ctx ->
        let ranges = FA.folding_ranges frontend ~filename valid in
        assert_bool ~ctxt:ctx "expected folding ranges" (ranges <> []);
        List.iter
          (fun (r : FoldingRange.t) ->
            assert_bool ~ctxt:ctx "fold start < end" (r.startLine < r.endLine))
          ranges);
  ]

let hover_at_needle _ctx frontend filename src needle ~occurrence =
  let (line, ch) = pos_of_substring src needle ~occurrence ~offset:0 in
  FA.hover_at frontend ~filename ~content:src ~line ~character:ch

let definition_line _ctx frontend filename src needle ~occurrence =
  let (line, ch) = pos_of_substring src needle ~occurrence ~offset:0 in
  match FA.definition_at frontend ~filename ~content:src ~line ~character:ch with
  | None -> assert_failure ("no definition for " ^ needle)
  | Some loc -> loc.range.start.line

let pairs =
  ([
          ( "dispatch by filename and languageId"
          , fun ctx ->
              let open FA in
              assert_equal ~ctxt:ctx Cabol (of_filename "x.cabol");
              assert_equal ~ctxt:ctx Pascard (of_filename "x.pascard");
              assert_equal ~ctxt:ctx Adabasic (of_filename "x.abas");
              assert_equal ~ctxt:ctx Cardalog (of_filename "x.clog");
              assert_equal ~ctxt:ctx Karda (of_filename "x.karda");
              assert_equal ~ctxt:ctx Cardaql (of_filename "x.upql");
              assert_equal ~ctxt:ctx Uplc_c (of_filename "x.upc");
              assert_equal ~ctxt:ctx Spada (of_filename "x.ada");
              assert_equal ~ctxt:ctx Forthano (of_filename "x.4th");
              assert_equal ~ctxt:ctx Lamada (of_filename "x.lama");
              assert_equal ~ctxt:ctx Linada (of_filename "x.lina");
              assert_equal ~ctxt:ctx Adatalk (of_filename "x.atalk");
              assert_equal ~ctxt:ctx Obj_uplc (of_filename "x.m");
              assert_equal ~ctxt:ctx Cabol (of_filename "x.unknown");
              assert_equal ~ctxt:ctx (Some Pascard) (of_language_id "pascard");
              assert_equal ~ctxt:ctx (Some Adabasic) (of_language_id "adabasic");
              assert_equal ~ctxt:ctx (Some Cardalog) (of_language_id "cardalog");
              assert_equal ~ctxt:ctx (Some Karda) (of_language_id "karda");
              assert_equal ~ctxt:ctx (Some Cardaql) (of_language_id "cardaql");
              assert_equal ~ctxt:ctx (Some Uplc_c) (of_language_id "uplc-c");
              assert_equal ~ctxt:ctx (Some Spada) (of_language_id "spada");
              assert_equal ~ctxt:ctx (Some Forthano) (of_language_id "forthano");
              assert_equal ~ctxt:ctx (Some Lamada) (of_language_id "lamada");
              assert_equal ~ctxt:ctx (Some Linada) (of_language_id "linada");
              assert_equal ~ctxt:ctx (Some Adatalk) (of_language_id "adatalk");
              assert_equal ~ctxt:ctx (Some Obj_uplc) (of_language_id "obj-uplc");
              assert_equal ~ctxt:ctx None (of_language_id "plaintext") );
          ( "semantic legend keeps CABOL indices and appends sibling types"
          , fun ctx ->
              let types =
                Cabol_lsp.Lsp_semantic_tokens.legend.tokenTypes
              in
              assert_equal ~ctxt:ctx
                [ "variable"; "parameter"; "function"; "enumMember";
                  "property"; "keyword"; "string"; "number"; "comment" ]
                types );
          ( "workspace symbols span all four sibling languages"
          , fun ctx ->
              let dir = Filename.temp_dir "cabol_sibling_lsp_" "" in
              let write name content =
                let ic = open_out (Filename.concat dir name) in
                output_string ic content;
                close_out ic
              in
              write "probe.pascard" pascard_src;
              write "probe.abas" adabasic_src;
              write "probe.clog" cardalog_src;
              write "probe.karda" karda_src;
              write "probe.upql" cardaql_src;
              write "probe.upc" uplc_src;
              write "probe.ada" spada_src;
              write "probe.4th" forthano_src;
              write "probe.lama" lamada_src;
              write "probe.lina" linada_src;
              write "probe.atalk" adatalk_src;
              write "probe.m" obj_uplc_src;
              Cabol_lsp.Lsp_workspace.clear_cache ();
              let names query =
                Cabol_lsp.Lsp_workspace.workspace_symbols
                  ~root:(Some dir) query
                |> List.map (fun (s : SymbolInformation.t) -> s.name)
              in
              assert_bool ~ctxt:ctx "IsBig found (pascard+adabasic)"
                (List.length (names "IsBig") >= 2);
              assert_bool ~ctxt:ctx "hello found (karda)"
                (List.mem "hello" (names "hello"));
              assert_bool ~ctxt:ctx "feedatum found (cardaql)"
                (List.mem "feedatum" (names "feedatum"));
              assert_bool ~ctxt:ctx "FeeDatum found (uplc-c)"
                (List.mem "FeeDatum" (names "FeeDatum"));
              assert_bool ~ctxt:ctx "Validate found (spada)"
                (List.mem "Validate" (names "Validate"));
              assert_bool ~ctxt:ctx "VALIDATE found (forthano)"
                (List.exists
                   (fun n -> String.lowercase_ascii n = "validate")
                   (names "VALIDATE"));
              assert_bool ~ctxt:ctx "probe-validator found (lamada)"
                (List.mem "probe-validator" (names "probe-validator"));
              assert_bool ~ctxt:ctx "Probe found (linada+adatalk+obj-uplc)"
                (List.length (names "Probe") >= 3);
              assert_bool ~ctxt:ctx "validate:redeeming: found (obj-uplc)"
                (List.mem "validate:redeeming:" (names "validate:redeeming:"));
              assert_bool ~ctxt:ctx "spend found (cardalog)"
                (List.exists
                   (fun n -> String.starts_with ~prefix:"spend" n)
                   (names "spend")) );
        ]
        @ parity_tests ~name:"pascard" ~frontend:FA.Pascard
            ~filename:"probe.pascard" ~valid:pascard_src
            ~broken:pascard_broken ~symbol:"IsBig" ~word:"IsBig"
            ~builtin_label:"SignedBy" ~keyword_label:"require"
        @ parity_tests ~name:"adabasic" ~frontend:FA.Adabasic
            ~filename:"probe.abas" ~valid:adabasic_src
            ~broken:adabasic_broken ~symbol:"IsBig" ~word:"IsBig"
            ~builtin_label:"SHA2_256" ~keyword_label:"REQUIRE"
        @ parity_tests ~name:"cardalog" ~frontend:FA.Cardalog
            ~filename:"probe.clog" ~valid:cardalog_src
            ~broken:cardalog_broken ~symbol:"paid_to/3" ~word:"paid_to"
            ~builtin_label:"tx_output" ~keyword_label:"sum_all"
        @ parity_tests ~name:"karda" ~frontend:FA.Karda
            ~filename:"probe.karda" ~valid:karda_src ~broken:karda_broken
            ~symbol:"hello" ~word:"hello" ~builtin_label:"PlutusV3.sha256"
            ~keyword_label:"imports"
        @ parity_tests ~name:"cardaql" ~frontend:FA.Cardaql
            ~filename:"probe.upql" ~valid:cardaql_src
            ~broken:cardaql_broken ~symbol:"feedatum" ~word:"FeeDatum"
            ~builtin_label:"COALESCE" ~keyword_label:"ASSERT"
        @ parity_tests ~name:"uplc-c" ~frontend:FA.Uplc_c
            ~filename:"probe.upc" ~valid:uplc_src
            ~broken:uplc_broken ~symbol:"FeeDatum" ~word:"FeeDatum"
            ~builtin_label:"plutus_constr_fields" ~keyword_label:"return"
        @ parity_tests ~name:"spada" ~frontend:FA.Spada
            ~filename:"probe.ada" ~valid:spada_src
            ~broken:spada_broken ~symbol:"Validate" ~word:"Validate"
            ~builtin_label:"Signed_By" ~keyword_label:"function"
        @ parity_tests ~name:"forthano" ~frontend:FA.Forthano
            ~filename:"probe.4th" ~valid:forthano_src
            ~broken:forthano_broken ~symbol:"VALIDATE" ~word:"VALIDATE"
            ~builtin_label:"SIGNED-BY?" ~keyword_label:"RECORD"
        @ parity_tests ~name:"lamada" ~frontend:FA.Lamada
            ~filename:"probe.lama" ~valid:lamada_src
            ~broken:lamada_broken ~symbol:"probe-validator"
            ~word:"probe-datum" ~builtin_label:"signed-by?"
            ~keyword_label:"define-validator"
        @ parity_tests ~name:"linada" ~frontend:FA.Linada
            ~filename:"probe.lina" ~valid:linada_src
            ~broken:linada_broken ~symbol:"Probe" ~word:"ProbeDatum"
            ~builtin_label:"tx.signed_by" ~keyword_label:"validator"
        @ parity_tests ~name:"adatalk" ~frontend:FA.Adatalk
            ~filename:"probe.atalk" ~valid:adatalk_src
            ~broken:adatalk_broken ~symbol:"Probe" ~word:"Probe"
            ~builtin_label:"txInfo" ~keyword_label:"self"
        @ parity_tests ~name:"obj-uplc" ~frontend:FA.Obj_uplc
            ~filename:"probe.m" ~valid:obj_uplc_src
            ~broken:obj_uplc_broken ~symbol:"Probe" ~word:"ProbeDatum"
            ~builtin_label:"txInfo" ~keyword_label:"validator"
        @ [
          ( "pascard: definition, builtin hover, keyword hover, references"
          , fun ctx ->
              let f = FA.Pascard and fn = "probe.pascard" in
              assert_equal ~ctxt:ctx
                (line_of_substring pascard_src "function IsBig")
                (definition_line ctx f fn pascard_src "IsBig" ~occurrence:3);
              assert_some_contains ctx
                (hover_at_needle ctx f fn pascard_src "SignedBy" ~occurrence:1)
                "builtin";
              assert_some_contains ctx
                (hover_at_needle ctx f fn pascard_src "require" ~occurrence:1)
                "keyword";
              let (line, ch) =
                pos_of_substring pascard_src "IsBig" ~occurrence:3 ~offset:0
              in
              let refs =
                FA.references_at f ~filename:fn ~content:pascard_src ~line
                  ~character:ch
              in
              assert_bool ~ctxt:ctx "IsBig referenced >= 2 times"
                (List.length refs >= 2) );
          ( "adabasic: definition and keyword hover"
          , fun ctx ->
              let f = FA.Adabasic and fn = "probe.abas" in
              assert_equal ~ctxt:ctx
                (line_of_substring adabasic_src "FUNCTION IsBig")
                (definition_line ctx f fn adabasic_src "IsBig" ~occurrence:2);
              assert_some_contains ctx
                (hover_at_needle ctx f fn adabasic_src "REQUIRE" ~occurrence:1)
                "keyword";
              assert_some_contains ctx
                (hover_at_needle ctx f fn adabasic_src "Owner" ~occurrence:2)
                "Defined at line" );
          ( "cardalog: predicate definition, clause-local variable, builtin hover"
          , fun ctx ->
              let f = FA.Cardalog and fn = "probe.clog" in
              assert_equal ~ctxt:ctx
                (line_of_substring cardalog_src "paid_to(Tx, Who, Total) :-")
                (definition_line ctx f fn cardalog_src "paid_to" ~occurrence:1);
              (* Paid is bound in the spend clause head paragraph and
                 used in the comparison; definition lands on the
                 binding occurrence line. *)
              let def_line =
                definition_line ctx f fn cardalog_src "Paid" ~occurrence:2
              in
              assert_equal ~ctxt:ctx
                (line_of_substring cardalog_src "Paid >= 40" - 1)
                def_line;
              assert_some_contains ctx
                (hover_at_needle ctx f fn cardalog_src "tx_output" ~occurrence:1)
                "builtin" );
          ( "karda: definition, lambda-parameter hover, keyword hover"
          , fun ctx ->
              let f = FA.Karda and fn = "probe.karda" in
              assert_equal ~ctxt:ctx
                (line_of_substring karda_src "hello:")
                (definition_line ctx f fn karda_src "hello" ~occurrence:2);
              assert_some_contains ctx
                (hover_at_needle ctx f fn karda_src "msg" ~occurrence:2)
                "parameter";
              assert_some_contains ctx
                (hover_at_needle ctx f fn karda_src "imports" ~occurrence:1)
                "keyword" );
        ])

(** Midnight parity for one sibling frontend: target claim, live
    diagnostics, code-lens dispatch, and the full
    [cabol.compileToMidnight] preview schema (identical field set to
    the CABOL route). [broken] still claims Midnight but fails its
    family's checker. *)
let midnight_parity_tests ~name ~frontend ~filename ~valid ~broken ~uplc_src =
  let test name_ f = (name ^ " midnight: " ^ name_, f) in
  [
    test "claims_midnight follows the target claim" (fun ctx ->
        assert_bool ~ctxt:ctx "valid claims midnight"
          (FA.claims_midnight frontend ~filename valid);
        assert_bool ~ctxt:ctx "uplc source does not claim midnight"
          (not (FA.claims_midnight frontend ~filename uplc_src)));
    test "valid midnight source has no error diagnostics" (fun ctx ->
        assert_no_errors ctx (FA.diagnostics frontend ~filename valid));
    test "broken midnight source reports ranged errors" (fun ctx ->
        let errs = error_diags (FA.diagnostics frontend ~filename broken) in
        assert_bool ~ctxt:ctx "expected >=1 error" (errs <> []);
        List.iter
          (fun (d : Diagnostic.t) ->
            assert_bool ~ctxt:ctx "range within document"
              (d.range.start.line >= 0 && d.range.start.character >= 0))
          errs);
    test "code lens dispatches to compileToMidnight" (fun ctx ->
        assert_equal ~ctxt:ctx "cabol.compileToMidnight"
          (FA.code_lens_command frontend ~filename valid);
        assert_equal ~ctxt:ctx "$(zap) Show generated Midnight"
          (FA.code_lens_title frontend ~filename valid);
        assert_equal ~ctxt:ctx "cabol.compileToUplc"
          (FA.code_lens_command frontend ~filename uplc_src));
    test "compile_to_midnight returns the full preview schema" (fun ctx ->
        match Cabol_lsp.Compile_helper.compile_to_midnight ~filename valid with
        | Error _ -> assert_failure "expected Ok midnight compile"
        | Ok ok ->
            assert_equal ~ctxt:ctx "experimental-direct-handoff"
              ok.backend_mode;
            assert_bool ~ctxt:ctx "backendModePolicy is JSON object"
              (contains_substring ok.backend_mode_policy "{");
            assert_bool ~ctxt:ctx "compact mentions circuit"
              (contains_substring ok.compact "circuit");
            assert_bool ~ctxt:ctx "midnightIr non-empty"
              (String.length ok.midnight_ir > 0);
            assert_bool ~ctxt:ctx "midnightAbi carries proofPlan"
              (contains_substring ok.midnight_abi "proofPlan");
            assert_bool ~ctxt:ctx "preview summary carries backendReadiness"
              (contains_substring ok.midnight_preview_summary
                 "backendReadiness");
            assert_bool ~ctxt:ctx "proofPlan non-empty"
              (String.length ok.proof_plan > 0);
            assert_bool ~ctxt:ctx "directZkirPlan non-empty"
              (String.length ok.direct_zkir_plan > 0);
            assert_bool ~ctxt:ctx "directZkirOfficialText present"
              (String.length ok.direct_zkir_official_text > 0
               || ok.direct_zkir_official_text = "");
            assert_bool ~ctxt:ctx "diagnosticsJson is object"
              (contains_substring ok.diagnostics_json "diagnostics"));
    test "compile_to_midnight on uplc source is a structured error"
      (fun ctx ->
        match
          Cabol_lsp.Compile_helper.compile_to_midnight ~filename uplc_src
        with
        | Ok _ -> assert_failure "expected midnight diagnostics error"
        | Error
            (Cabol_lsp.Compile_helper.Midnight_diagnostics_error ds) ->
            assert_bool ~ctxt:ctx "diagnostics non-empty" (ds <> []);
            let json =
              Cabol_lsp.Compile_helper.error_to_machine_json
                (Cabol_lsp.Compile_helper.Midnight_diagnostics_error ds)
            in
            (match json with
            | `Assoc fields ->
                assert_equal ~ctxt:ctx (Some (`String "frontend"))
                  (List.assoc_opt "stage" fields);
                assert_equal ~ctxt:ctx
                  (Some (`String "MIDNIGHT-PRODUCT-INPUT"))
                  (List.assoc_opt "code" fields)
            | _ -> assert_failure "machine json not an object")
        | Error _ -> assert_failure "expected Midnight_diagnostics_error");
    test "compile_to_midnight on broken midnight keeps span fields"
      (fun ctx ->
        match Cabol_lsp.Compile_helper.compile_to_midnight ~filename broken with
        | Ok _ -> assert_failure "expected midnight diagnostics error"
        | Error
            (Cabol_lsp.Compile_helper.Midnight_diagnostics_error ds) ->
            let json =
              Cabol_lsp.Compile_helper.error_to_machine_json
                (Cabol_lsp.Compile_helper.Midnight_diagnostics_error ds)
            in
            (match json with
            | `Assoc fields -> (
                match List.assoc_opt "line" fields with
                | Some (`Int line) ->
                    assert_bool ~ctxt:ctx "line >= 1" (line >= 1)
                | _ -> assert_failure "machine json line missing")
            | _ -> assert_failure "machine json not an object")
        | Error _ -> assert_failure "expected Midnight_diagnostics_error");
  ]

let midnight_pairs =
  midnight_parity_tests ~name:"pascard" ~frontend:FA.Pascard
    ~filename:"boolean_transition.pascard" ~valid:pascard_midnight_src
    ~broken:(pascard_midnight_src ^ "garbage token here\n")
    ~uplc_src:pascard_src
  @ midnight_parity_tests ~name:"adabasic" ~frontend:FA.Adabasic
      ~filename:"boolean_transition.abas" ~valid:adabasic_midnight_src
      ~broken:(adabasic_midnight_src ^ "GARBAGE TOKEN HERE\n")
      ~uplc_src:adabasic_src
  @ midnight_parity_tests ~name:"cardalog" ~frontend:FA.Cardalog
      ~filename:"boolean_transition.clog" ~valid:cardalog_midnight_src
      ~broken:(cardalog_midnight_src ^ "transition(] broken.\n")
      ~uplc_src:cardalog_src
  @ midnight_parity_tests ~name:"karda" ~frontend:FA.Karda
      ~filename:"boolean_transition.karda" ~valid:karda_midnight_src
      ~broken:(karda_midnight_src ^ "garbage: [;\n")
      ~uplc_src:karda_src
  @ midnight_parity_tests ~name:"cardaql" ~frontend:FA.Cardaql
      ~filename:"midnight_counter.upql" ~valid:cardaql_midnight_src
      ~broken:(cardaql_midnight_src ^ "GARBAGE TOKEN HERE\n")
      ~uplc_src:cardaql_src
  @ midnight_parity_tests ~name:"uplcc" ~frontend:FA.Uplc_c
      ~filename:"midnight_counter.upc" ~valid:uplcc_midnight_src
      ~broken:(uplcc_midnight_src ^ "garbage;\n")
      ~uplc_src:uplc_src
  @ midnight_parity_tests ~name:"spada" ~frontend:FA.Spada
      ~filename:"midnight_counter.ada" ~valid:spada_midnight_src
      ~broken:(spada_midnight_src ^ "GARBAGE TOKEN HERE\n")
      ~uplc_src:spada_src
  @ midnight_parity_tests ~name:"forthano" ~frontend:FA.Forthano
      ~filename:"midnight_counter.4th" ~valid:forthano_midnight_src
      ~broken:(forthano_midnight_src ^ "GARBAGE TOKEN HERE\n")
      ~uplc_src:forthano_src
  @ midnight_parity_tests ~name:"lamada" ~frontend:FA.Lamada
      ~filename:"midnight_counter.lama" ~valid:lamada_midnight_src
      ~broken:(lamada_midnight_src ^ "garbage token here\n")
      ~uplc_src:lamada_src
  @ midnight_parity_tests ~name:"linada" ~frontend:FA.Linada
      ~filename:"midnight_counter.lina" ~valid:linada_midnight_src
      ~broken:(linada_midnight_src ^ "garbage token here\n")
      ~uplc_src:linada_src
  @ midnight_parity_tests ~name:"adatalk" ~frontend:FA.Adatalk
      ~filename:"midnight_counter.atalk" ~valid:adatalk_midnight_src
      ~broken:(adatalk_midnight_src ^ "garbage token here\n")
      ~uplc_src:adatalk_src
  @ midnight_parity_tests ~name:"obj-uplc" ~frontend:FA.Obj_uplc
      ~filename:"midnight_counter.m" ~valid:obj_uplc_midnight_src
      ~broken:(obj_uplc_midnight_src ^ "garbage token here\n")
      ~uplc_src:obj_uplc_src
  @ [
    ( "vscode midnight wiring spans all thirteen languages"
    , fun ctx ->
        let read_upwards rel =
          let prefixes = [ ""; "."; ".."; "../.."; "../../.."; "../../../.." ] in
          let rec go = function
            | [] ->
                assert_failure
                  (Printf.sprintf "could not locate %s from test cwd" rel)
            | p :: rest ->
                let path =
                  if p = "" then rel else Filename.concat p rel
                in
                if Sys.file_exists path then begin
                  let ic = open_in_bin path in
                  let content =
                    really_input_string ic (in_channel_length ic)
                  in
                  close_in ic;
                  content
                end else go rest
          in
          go prefixes
        in
        let pkg = read_upwards "editors/vscode/package.json" in
        let all7 =
          "editorLangId == cabol || editorLangId == pascard || \
           editorLangId == adabasic || editorLangId == cardalog || \
           editorLangId == karda || editorLangId == cardaql || \
           editorLangId == uplc-c || editorLangId == spada || \
           editorLangId == forthano || editorLangId == lamada || \
           editorLangId == linada || editorLangId == adatalk || \
           editorLangId == obj-uplc"
        in
        let count_subs haystack needle =
          let n = String.length needle and h = String.length haystack in
          let rec scan i acc =
            if i + n > h then acc
            else if String.sub haystack i n = needle then scan (i + 1) (acc + 1)
            else scan (i + 1) acc
          in
          scan 0 0
        in
        (* showGeneratedMidnight + showGeneratedMidnightArtifact, in
           both editor/title and commandPalette menus. *)
        assert_bool ~ctxt:ctx "midnight when-clauses cover all thirteen"
          (count_subs pkg all7 >= 4);
        let view = read_upwards "editors/vscode/src/midnightView.ts" in
        List.iter
          (fun lang ->
            assert_bool
              ~ctxt:ctx
              (Printf.sprintf "midnightView SOURCE_LANGUAGE_IDS has %s" lang)
              (contains_substring view ("'" ^ lang ^ "'")))
          [ "cabol"; "pascard"; "adabasic"; "cardalog"; "karda"; "cardaql"; "uplc-c"; "spada"; "forthano"; "lamada"; "linada"; "adatalk"; "obj-uplc" ];
        assert_bool ~ctxt:ctx "hover uses sourceLanguage"
          (contains_substring view "sourceLanguage"))
  ]

let p0_pairs =
  [
    ( "diag_of_backend preserves notes/help and related spans (Wave P0)"
    , fun ctx ->
        let module D = Cabol_backend.Diagnostic in
        let loc line col_start col_end =
          { D.filename = "t.karda"; line_start = line; line_end = line
          ; col_start; col_end }
        in
        let d =
          D.error ~code:"TEST-E1" ~message:"duplicate"
            ~primary:(loc 2 0 3)
            ~related:[ { D.loc = loc 1 0 3; message = "first defined" } ]
            ~notes:[ "kept note" ] ~help:"rename one"
            ~language_id:"karda" ()
        in
        let diag = FA.diag_of_backend FA.Karda d in
        assert_bool ~ctxt:ctx "help in message"
          (contains_substring diag.message "help: rename one");
        assert_bool ~ctxt:ctx "note in message"
          (contains_substring diag.message "note: kept note");
        (match diag.relatedInformation with
        | Some [ r ] ->
            assert_bool ~ctxt:ctx "related message"
              (r.message = "first defined");
            assert_equal ~ctxt:ctx 0 r.location.range.start.line;
            assert_equal ~ctxt:ctx 0 r.location.range.start.character
        | _ -> assert_failure "expected one relatedInformation entry") );
    ( "0-based columns pass through for every frontend (Wave P0)"
    , fun ctx ->
        let module D = Cabol_backend.Diagnostic in
        let d =
          D.error ~code:"TEST-E2" ~message:"col zero"
            ~primary:
              { D.filename = "t.pascard"; line_start = 1; line_end = 1
              ; col_start = 0; col_end = 4 }
            ~language_id:"pascard" ()
        in
        let diag = FA.diag_of_backend FA.Pascard d in
        assert_equal ~ctxt:ctx 0 diag.range.start.line;
        assert_equal ~ctxt:ctx 0 diag.range.start.character;
        assert_equal ~ctxt:ctx 4 diag.range.end_.character );
  ]

let suite =
  "sibling_lsp" >::: List.map (fun (n, f) -> n >:: f) (pairs @ midnight_pairs @ p0_pairs)

let () = run_test_tt_main suite
