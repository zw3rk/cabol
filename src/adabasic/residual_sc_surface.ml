(** W8-001: AdaBasic residual SC surface → Residual_sc_pred.

      PROGRAM Name
      REQUIRE HAS_SIGNER <pkh>
      REQUIRE TX_LOWER_BOUND >= <deadline>
      REQUIRE VALUE_PAID_TO <addr> >= <need>
      ACCEPT

    Multi-leg prefers paid residual compile (strongest residual walk).
    No LINQ. *)

module R = Cabol_backend.Residual_sc_pred
module Arts = Cabol_backend.Backend_artifacts

type leg =
  | Signer of string
  | Valid of int
  | Paid of string * int

let strip_q s =
  let n = String.length s in
  if n >= 2 && s.[0] = '"' && s.[n - 1] = '"' then String.sub s 1 (n - 2)
  else s

let is_noise s =
  let t = String.trim s in
  t = ""
  || (String.length t > 0 && t.[0] = '\'')
  || String.starts_with ~prefix:"REM" (String.uppercase_ascii t)

let parse_legs (src : string) : leg list option =
  let lines =
    src |> String.split_on_char '\n'
    |> List.map String.trim
    |> List.filter (fun s -> not (is_noise s) && s.[0] <> '\'')
  in
  let legs = ref [] in
  let hit = ref false in
  List.iter
    (fun line ->
      let u = String.uppercase_ascii line in
      let toks =
        line |> String.split_on_char ' ' |> List.map String.trim
        |> List.filter (( <> ) "")
      in
      let ut = List.map String.uppercase_ascii toks in
      match (ut, toks) with
      | "PROGRAM" :: _, _ -> ()
      | "ACCEPT" :: _, _ | "REJECT" :: _, _ -> ()
      | [ "REQUIRE"; "HAS_SIGNER"; _ ], [ _; _; pkh ] ->
          hit := true;
          legs := Signer (strip_q pkh) :: !legs
      | [ "REQUIRE"; "TX_LOWER_BOUND"; ">="; _ ], [ _; _; _; n ] -> (
          hit := true;
          match int_of_string_opt n with
          | Some d -> legs := Valid d :: !legs
          | None -> ())
      | [ "REQUIRE"; "VALUE_PAID_TO"; _; ">="; _ ], [ _; _; addr; _; n ] -> (
          hit := true;
          match int_of_string_opt n with
          | Some need -> legs := Paid (strip_q addr, need) :: !legs
          | None -> ())
      | _ when String.starts_with ~prefix:"REQUIRE HAS_SIGNER" u
               || String.starts_with ~prefix:"REQUIRE TX_LOWER" u
               || String.starts_with ~prefix:"REQUIRE VALUE_PAID" u ->
          hit := true
      | _ -> ())
    lines;
  if !hit && !legs <> [] then Some (List.rev !legs) else None

let compile_legs ?(residual_mode = Arts.Residual) (legs : leg list) =
  let paid = List.find_map (function Paid (a, n) -> Some (a, n) | _ -> None) legs in
  let valid = List.find_map (function Valid n -> Some n | _ -> None) legs in
  let signer = List.find_map (function Signer p -> Some p | _ -> None) legs in
  match (paid, valid, signer) with
  | Some (addr, need), _, _ ->
      R.compile_value_paid_to_ge ~residual_mode ~addr ~need ()
  | None, Some deadline, _ ->
      R.compile_validity_lower_ok ~residual_mode ~deadline ()
  | None, None, Some pkh -> R.compile_signer_member ~residual_mode ~pkh ()
  | _ ->
      {
        artifacts = None;
        diagnostics =
          [
            Cabol_backend.Diagnostic.error ~code:"ABAS-PARSE"
              ~message:"residual SC surface: no HAS_SIGNER/TX_LOWER_BOUND/VALUE_PAID_TO"
              ~language_id:"adabasic" ~origin:Cabol_backend.Diagnostic.Parser ();
          ];
      }

let contains_ci hay needle =
  let h = String.lowercase_ascii hay and n = String.lowercase_ascii needle in
  let nh = String.length h and nn = String.length n in
  let rec scan i =
    if i + nn > nh then false
    else if String.sub h i nn = n then true
    else scan (i + 1)
  in
  nn = 0 || scan 0

let mode_of_src src =
  if contains_ci src "fixture-residual" || contains_ci src "mode: fixture" then
    Arts.Fixture_residual
  else Arts.Residual

let try_compile ?residual_mode (src : string) =
  match parse_legs src with
  | None -> None
  | Some legs ->
      let residual_mode =
        match residual_mode with Some m -> m | None -> mode_of_src src
      in
      Some (compile_legs ~residual_mode legs)
