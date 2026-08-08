(** W8/W11: PasCard residual SC surface forms → Residual_sc_pred.

    Residual-SC-only programs (line surface; not full Menhir):

      program Name
      require-tx-signed-by <pkh>   (* may repeat — And of all *)
      require-tx-lower-bound <deadline>
      require-tx-value-paid-to <addr> <need>
      accept

    Wave 11 integrity (D009–D011):
    - unknown non-comment lines → hard error (not silent ignore)
    - reject → hard error on residual SC route
    - malformed ints → hard error
    - multi signer → residual And (not find_map collapse) *)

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
  if n >= 2 && ((s.[0] = '"' && s.[n - 1] = '"') || (s.[0] = '\'' && s.[n - 1] = '\''))
  then String.sub s 1 (n - 2)
  else s

let is_comment s =
  let t = String.trim s in
  t = "" || (String.length t > 0 && t.[0] = '#')

let parse_legs (src : string) : parse_result =
  let lines =
    src |> String.split_on_char '\n'
    |> List.map String.trim
    |> List.filter (fun s -> not (is_comment s))
  in
  let legs = ref [] in
  let residual_kw = ref false in
  let err = ref None in
  List.iter
    (fun line ->
      if !err = None then
        let low = String.lowercase_ascii line in
        let toks =
          line |> String.split_on_char ' ' |> List.map String.trim
          |> List.filter (( <> ) "")
        in
        match toks with
        | [] -> ()
        | "program" :: _ | "Program" :: _ -> ()
        | "params" :: _ | "purpose" :: _ -> ()
        | "accept" :: _ | "Accept" :: _ -> ()
        | "reject" :: _ | "Reject" :: _ when !residual_kw ->
            err :=
              Some
                "residual SC surface: REJECT is not allowed (use ACCEPT; \
                 missing requirements reject on-chain)"
        | "reject" :: _ | "Reject" :: _ ->
            (* Ordinary case/when reject branches → not residual SC route. *)
            ()
        | a :: b :: [] when String.lowercase_ascii a = "require-tx-signed-by" ->
            residual_kw := true;
            legs := Signer (strip_q b) :: !legs
        | a :: b :: [] when String.lowercase_ascii a = "require-tx-lower-bound"
          -> (
            residual_kw := true;
            match int_of_string_opt b with
            | Some n -> legs := Valid n :: !legs
            | None ->
                err :=
                  Some
                    (Printf.sprintf
                       "residual SC surface: invalid lower-bound int %S" b))
        | a :: b :: c :: []
          when String.lowercase_ascii a = "require-tx-value-paid-to" -> (
            residual_kw := true;
            match int_of_string_opt c with
            | Some n -> legs := Paid (strip_q b, n) :: !legs
            | None ->
                err :=
                  Some
                    (Printf.sprintf
                       "residual SC surface: invalid value-paid-to need %S" c))
        | _ when String.starts_with ~prefix:"require-tx-" low ->
            residual_kw := true;
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: malformed residual require %S" line)
        | _ when !residual_kw ->
            (* After residual-tx requires started, no other surface lines. *)
            err :=
              Some
                (Printf.sprintf
                   "residual SC surface: unknown line (not ignored): %S" line)
        | _ ->
            (* Ordinary require/let/if/case → not residual SC route. *)
            ())
    lines;
  match !err with
  | Some msg -> Residual_error msg
  | None ->
      if !residual_kw && !legs <> [] then Residual (List.rev !legs)
      else if !residual_kw && !legs = [] then
        Residual_error "residual SC surface: residual keywords but no valid legs"
      else Not_residual

let compile_legs ?(residual_mode = Arts.Residual) (legs : leg list) :
    Cabol_backend.Compile.compile_outcome =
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

let mode_of_src (src : string) : Arts.residual_mode =
  if contains_ci src "fixture-residual" || contains_ci src "mode: fixture" then
    Arts.Fixture_residual
  else Arts.Residual

let error_outcome msg : Cabol_backend.Compile.compile_outcome =
  {
    artifacts = None;
    diagnostics =
      [
        Cabol_backend.Diagnostic.error ~code:"PC-RESIDUAL-SC" ~message:msg
          ~language_id:"pascard" ~origin:Cabol_backend.Diagnostic.Parser ();
      ];
  }

(** [Some outcome] when [src] is residual-SC surface (success or residual error).
    [None] when the program is not residual-SC (fall through to full parser). *)
let try_compile ?residual_mode (src : string) :
    Cabol_backend.Compile.compile_outcome option =
  match parse_legs src with
  | Not_residual -> None
  | Residual_error msg -> Some (error_outcome msg)
  | Residual legs ->
      let residual_mode =
        match residual_mode with Some m -> m | None -> mode_of_src src
      in
      Some (compile_legs ~residual_mode legs)
