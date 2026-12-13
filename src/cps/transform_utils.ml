(** The shared backend serializes access to its fresh-name supply. *)
let compiler_state_mutex = Mutex.create ()

let with_compiler_state_lock body =
  Mutex.lock compiler_state_mutex;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock compiler_state_mutex)
    body

let var_counter = ref 0

let current_stmt_loc : Cabol_common.Ast.loc option ref = ref None

let fresh_var prefix =
  incr var_counter;
  Printf.sprintf "%s_%d" prefix !var_counter

(** Exact-power-of-10 by integer arithmetic (a float [10.0 **] would
    round above 2^53). *)
let int_pow10 n =
  let rec go i acc = if i <= 0 then acc else go (i - 1) (acc * 10) in
  go n 1

(** Source span of a token string object. [occ_loc_of names name] is
    the span the parser recorded for this exact occurrence ([==]), or
    [None] for a desugared or synthesized identifier with no source
    occurrence. Refusals locate the specific mismatching token
    through this, falling back to the enclosing span when the token
    was never noted. *)
let occ_loc_of names name =
  match List.find_opt (fun (s, _, _) -> s == name) names with
  | Some (_, _, l) -> Some l
  | None -> None

let reset_var_counter () =
  var_counter := 0;
  current_stmt_loc := None

(** Run [body ()] with [current_stmt_loc] temporarily set to [loc].
    Restores the previous value (even on exception) so nested
    statement transforms compose correctly. *)
let with_stmt_loc loc body =
  let saved = !current_stmt_loc in
  current_stmt_loc := Some loc;
  let result =
    try body ()
    with e -> current_stmt_loc := saved; raise e
  in
  current_stmt_loc := saved;
  result

let fresh_cont prefix = fresh_var (prefix ^ "_k")
