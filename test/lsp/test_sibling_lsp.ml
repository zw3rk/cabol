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

let pascard_broken = "program Broken; plutus v3; begin accept end\n"
let adabasic_broken = "CONTRACT Broken\nTARGET Cardano.PlutusV3\nVALIDATOR Main\n  ACCEPT\n"
let cardalog_broken = "spend(] :- broken.\n"
let karda_broken = "imports:`PlutusV3;\nvalidator: PlutusV3.validator[;\n"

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
        | Error (Cabol_lsp.Compile_helper.Frontend_error msg) ->
            assert_bool ~ctxt:ctx "error message non-empty"
              (String.length msg > 0);
            let json =
              Cabol_lsp.Compile_helper.error_to_machine_json
                (Cabol_lsp.Compile_helper.Frontend_error msg)
            in
            (match json with
            | `Assoc fields ->
                assert_equal ~ctxt:ctx (Some (`String "frontend"))
                  (List.assoc_opt "stage" fields)
            | _ -> assert_failure "machine json not an object")
        | Error _ -> assert_failure "expected Frontend_error variant");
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
              assert_equal ~ctxt:ctx Cabol (of_filename "x.unknown");
              assert_equal ~ctxt:ctx (Some Pascard) (of_language_id "pascard");
              assert_equal ~ctxt:ctx (Some Adabasic) (of_language_id "adabasic");
              assert_equal ~ctxt:ctx (Some Cardalog) (of_language_id "cardalog");
              assert_equal ~ctxt:ctx (Some Karda) (of_language_id "karda");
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

let suite =
  "sibling_lsp" >::: List.map (fun (n, f) -> n >:: f) pairs

let () = run_test_tt_main suite
