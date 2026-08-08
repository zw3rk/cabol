(** W8/W11: AdaBasic residual SC surface → Residual_sc_pred.

      PROGRAM Name
      REQUIRE HAS_SIGNER <pkh>   (* may repeat — And *)
      REQUIRE TX_LOWER_BOUND >= <deadline>
      REQUIRE VALUE_PAID_TO <addr> >= <need>
      ACCEPT

    Wave 11: REJECT is a hard error on residual SC route (D010);
    unknown lines and malformed ints are hard errors (D009);
    multi HAS_SIGNER is residual And (D011). No LINQ. *)

module R = Cabol_backend.Residual_sc_pred
module Arts = Cabol_backend.Backend_artifacts

type leg =
  | Signer of string
  | Valid of int
  | Paid of string * int

type parse_result =
  | Not_residual
  | Residual of leg list
  | Residual_error of string

let strip_q s =
  let n = String.length s in
  if n >= 2 && s.[0] = '"' && s.[n - 1] = '"' then String.sub s 1 (n - 2)
  else s

let is_noise s =
  let t = String.trim s in
  t = ""
  || (String.length t > 0 && t.[0] = '\'')
  || String.starts_with ~prefix:"REM" (String.uppercase_ascii t)

let parse_legs (src : string) : parse_result =
  let lines =
    src |> String.split_on_char '\n'
    |> List.map String.trim
    |> List.filter (fun s -> not (is_noise s) && String.length s > 0 && s.[0] <> '\'')
  in
  let legs = ref [] in
  let hit = ref false in
  let err = ref None in
  List.iter
    (fun line ->
      if !err = None then
        let u = String.uppercase_ascii line in
        let toks =
          line |> String.split_on_char ' ' |> List.map String.trim
          |> List.filter (( <> ) "")
        in
        let ut = List.map String.uppercase_ascii toks in
        match (ut, toks) with
        | "PROGRAM" :: _, _ -> ()
        | "ACCEPT" :: _, _ -> ()
        | "REJECT" :: _, _ when !hit ->
            err :=
              Some
                "residual SC surface: REJECT is not allowed (use ACCEPT; \
                 missing requirements reject on-chain)"
        | "REJECT" :: _, _ ->
            (* Host-fold IF/ELSE REJECT → normal AdaBasic path. *)
            ()
        | [ "REQUIRE"; "HAS_SIGNER"; _ ], [ _; _; pkh ] ->
            hit := true;
            legs := Signer (strip_q pkh) :: !legs
        | [ "REQUIRE"; "TX_LOWER_BOUND"; ">="; _ ], [ _; _; _; n ] -> (
            hit := true;
            match int_of_string_opt n with
            | Some d -> legs := Valid d :: !legs
            | None ->
                err :=
                  Some
                    (Printf.sprintf
                       "residual SC surface: invalid TX_LOWER_BOUND %S" n))
        | [ "REQUIRE"; "VALUE_PAID_TO"; _; ">="; _ ], [ _; _; addr; _; n ] -> (
            hit := true;
            match int_of_string_opt n with
            | Some need -> legs := Paid (strip_q addr, need) :: !legs
            | None ->
                err :=
                  Some
                    (Printf.sprintf
                       "residual SC surface: invalid VALUE_PAID_TO need %S" n))
        | _ when String.starts_with ~prefix:"REQUIRE HAS_SIGNER" u
                 || String.starts_with ~prefix:"REQUIRE TX_LOWER" u
                 || String.starts_with ~prefix:"REQUIRE VALUE_PAID" u ->
            (* Malformed residual require (token shape mismatched). *)
            hit := true;
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: malformed residual REQUIRE %S" line)
        | _ when !hit ->
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: unknown line (not ignored): %S" line)
        | _ ->
            (* Other REQUIRE / DIM / FOR EACH → not residual SC route. *)
            ())
    lines;
  match !err with
  | Some msg -> Residual_error msg
  | None ->
      if !hit && !legs <> [] then Residual (List.rev !legs)
      else if !hit then
        Residual_error "residual SC surface: residual keywords but no valid legs"
      else Not_residual

let compile_legs ?(residual_mode = Arts.Residual) (legs : leg list) =
  let signers =
    List.filter_map (function Signer p -> Some p | _ -> None) legs
  in
  let paid =
    List.find_map (function Paid (a, n) -> Some (a, n) | _ -> None) legs
  in
  let valid = List.find_map (function Valid n -> Some n | _ -> None) legs in
  R.compile_residual_sc_legs ~residual_mode ~signers ?deadline:valid ?paid ()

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

let error_outcome msg =
  {
    Cabol_backend.Compile.artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"ABAS-RESIDUAL-SC" ~message:msg
          ~language_id:"adabasic" ~origin:Cabol_backend.Diagnostic.Parser ();
      ];
  }

let try_compile ?residual_mode (src : string) =
  match parse_legs src with
  | Not_residual -> None
  | Residual_error msg -> Some (error_outcome msg)
  | Residual legs ->
      let residual_mode =
        match residual_mode with Some m -> m | None -> mode_of_src src
      in
      Some (compile_legs ~residual_mode legs)
