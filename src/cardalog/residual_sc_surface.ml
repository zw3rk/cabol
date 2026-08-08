(** W8/W11: CardaLog residual SC surface → Residual_sc_pred.

      tx_signed_by(ben).
      tx_lower_bound(1000).
      tx_paid_to(ben, 40).
      :- residual_sc.

    Wave 11 (D012): residual SC route requires [:- residual_sc.] goal.
    Multi tx_signed_by → residual And. Unknown non-comment lines → error. *)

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

let parse_legs (src : string) : parse_result =
  let lines =
    src |> String.split_on_char '\n'
    |> List.map String.trim
    |> List.filter (fun s ->
           s <> "" && not (String.length s > 0 && s.[0] = '%'))
  in
  let legs = ref [] in
  let hit = ref false in
  let has_residual_sc_goal = ref false in
  let err = ref None in
  List.iter
    (fun line ->
      if !err = None then
        let low = String.lowercase_ascii line in
        let line_s =
          if String.length line > 0 && line.[String.length line - 1] = '.' then
            String.sub line 0 (String.length line - 1)
          else line
        in
        let low_s = String.lowercase_ascii line_s in
        if String.starts_with ~prefix:":- residual_sc" low_s
           || String.starts_with ~prefix:":-residual_sc" low_s
        then has_residual_sc_goal := true
        else if String.starts_with ~prefix:"tx_signed_by(" low_s then (
          try
            hit := true;
            let i = String.index line_s '(' in
            let j = String.rindex line_s ')' in
            let pkh =
              strip_q (String.trim (String.sub line_s (i + 1) (j - i - 1)))
            in
            legs := Signer pkh :: !legs
          with _ ->
            err := Some "residual SC surface: malformed tx_signed_by")
        else if String.starts_with ~prefix:"tx_lower_bound(" low_s then (
          try
            hit := true;
            let i = String.index line_s '(' in
            let j = String.rindex line_s ')' in
            let n = String.trim (String.sub line_s (i + 1) (j - i - 1)) in
            match int_of_string_opt n with
            | Some d -> legs := Valid d :: !legs
            | None ->
                err :=
                  Some
                    (Printf.sprintf
                       "residual SC surface: invalid tx_lower_bound %S" n)
          with _ ->
            err := Some "residual SC surface: malformed tx_lower_bound")
        else if String.starts_with ~prefix:"tx_paid_to(" low_s then (
          try
            hit := true;
            let i = String.index line_s '(' in
            let j = String.rindex line_s ')' in
            let inner = String.sub line_s (i + 1) (j - i - 1) in
            match String.split_on_char ',' inner with
            | [ a; n ] -> (
                match int_of_string_opt (String.trim n) with
                | Some need ->
                    legs := Paid (strip_q (String.trim a), need) :: !legs
                | None ->
                    err :=
                      Some
                        (Printf.sprintf
                           "residual SC surface: invalid tx_paid_to need %S" n))
            | _ -> err := Some "residual SC surface: malformed tx_paid_to"
          with _ -> err := Some "residual SC surface: malformed tx_paid_to")
        else if !hit || !has_residual_sc_goal then
          (* FACT/RULE/THRESHOLD mixed with residual SC → refuse residual route. *)
          if
            String.starts_with ~prefix:"fact " low
            || String.starts_with ~prefix:"rule " low
            || String.starts_with ~prefix:"threshold" low
            || String.starts_with ~prefix:"forbid" low
            || String.starts_with ~prefix:"predicate" low
            || String.starts_with ~prefix:"column" low
          then
            err :=
              Some
                "residual SC surface: FACT/RULE/THRESHOLD not allowed on \
                 residual_sc route (use normal CardaLog path)"
          else if not (String.starts_with ~prefix:":-" low_s) then
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: unknown line (not ignored): %S" line))
    lines;
  match !err with
  | Some msg -> Residual_error msg
  | None ->
      (* D012: require residual_sc goal for residual SC product route. *)
      if !hit && !legs <> [] && !has_residual_sc_goal then
        Residual (List.rev !legs)
      else if !hit && !legs <> [] && not !has_residual_sc_goal then
        (* Fall through to normal CardaLog surface (Not residual special route). *)
        Not_residual
      else if !has_residual_sc_goal && !legs = [] then
        Residual_error "residual SC surface: :- residual_sc. but no tx_* facts"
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
        Cabol_backend.Diagnostic.error ~code:"CLOG-RESIDUAL-SC" ~message:msg
          ~language_id:"cardalog" ~origin:Cabol_backend.Diagnostic.Parser ();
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
