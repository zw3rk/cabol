type measured_cost = { cpu : int; memory : int }

type execution_cost =
  | Measured of measured_cost
  | Cost_unavailable of string

type process_capture = {
  status : Unix.process_status;
  stdout : string;
  stderr : string;
}

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let bounded_read_file path =
  let input = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr input)
    (fun () ->
      let limit = 4 * 1024 * 1024 in
      let buffer = Buffer.create 1024 in
      let rec loop count =
        if count >= limit then Error "subprocess output exceeded 4 MiB"
        else
          try
            Buffer.add_char buffer (input_char input);
            loop (count + 1)
          with End_of_file -> Ok (Buffer.contents buffer)
      in
      loop 0)

let waitpid_nointr pid =
  let rec loop () =
    try Unix.waitpid [] pid with
    | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
  in
  loop ()

let create_process_with_timeout argv stdin_fd stdout_fd stderr_fd =
  try Unix.create_process "timeout" argv stdin_fd stdout_fd stderr_fd with
  | Unix.Unix_error ((Unix.ENOENT | Unix.ENOTDIR), _, _) ->
      Unix.create_process "gtimeout" argv stdin_fd stdout_fd stderr_fd

let run_pluc ~arguments uplc_text =
  let input_path = Filename.temp_file "adabasic_pluc_" ".uplc" in
  let stdout_path = Filename.temp_file "adabasic_pluc_" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic_pluc_" ".stderr" in
  let paths = [ input_path; stdout_path; stderr_path ] in
  let cleanup () =
    List.iter (fun path -> try Sys.remove path with Sys_error _ -> ()) paths
  in
  Fun.protect ~finally:cleanup (fun () ->
    let output = open_out_bin input_path in
    Fun.protect ~finally:(fun () -> close_out_noerr output)
      (fun () -> output_string output uplc_text);
    let child = ref None in
    let stdin_fd = ref None in
    let stdout_fd = ref None in
    let stderr_fd = ref None in
    let close_fd fd_ref =
      match !fd_ref with
      | None -> ()
      | Some fd -> fd_ref := None; close_noerr fd
    in
    Fun.protect
      ~finally:(fun () ->
        close_fd stdin_fd;
        close_fd stdout_fd;
        close_fd stderr_fd;
        match !child with
        | None -> ()
        | Some pid ->
            (try ignore (waitpid_nointr pid) with Unix.Unix_error _ -> ());
            child := None)
      (fun () ->
        let input = Unix.openfile input_path [Unix.O_RDONLY] 0o600 in
        stdin_fd := Some input;
        let output =
          Unix.openfile stdout_path
            [Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC] 0o600
        in
        stdout_fd := Some output;
        let errors =
          Unix.openfile stderr_path
            [Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC] 0o600
        in
        stderr_fd := Some errors;
        let argv =
          Array.of_list
            ([ "timeout"; "-k"; "2s"; "20s"; "pluc"; "--timeout"; "15" ]
             @ arguments @ [input_path])
        in
        let pid = create_process_with_timeout argv input output errors in
        child := Some pid;
        close_fd stdin_fd;
        close_fd stdout_fd;
        close_fd stderr_fd;
        let _, status = waitpid_nointr pid in
        child := None;
        match bounded_read_file stdout_path, bounded_read_file stderr_path with
        | Ok stdout, Ok stderr -> Ok { status; stdout; stderr }
        | Error message, _ | _, Error message -> Error message))

let status_code = function Unix.WEXITED code -> code | _ -> -1

let flat_measure uplc_text =
  try
    match run_pluc ~arguments:["--echo"; "--output-format"; "flat"] uplc_text with
    | Error reason -> Error reason
    | Ok capture when status_code capture.status <> 0 ->
        Error (Printf.sprintf "pluc flat encoding exited %d: %s"
                 (status_code capture.status) (String.trim capture.stderr))
    | Ok capture when String.length capture.stdout = 0 ->
        Error "pluc flat encoding produced empty output"
    | Ok capture -> Ok (Bytes.of_string capture.stdout)
  with exn ->
    Error (Printf.sprintf "pluc flat encoding exception: %s"
             (Printexc.to_string exn))

let replace_all ~needle ~replacement text =
  let needle_length = String.length needle in
  if needle_length = 0 then text
  else
    let text_length = String.length text in
    let buffer = Buffer.create text_length in
    let rec scan index =
      if index >= text_length then ()
      else if index + needle_length <= text_length
              && String.sub text index needle_length = needle then
        (Buffer.add_string buffer replacement; scan (index + needle_length))
      else (Buffer.add_char buffer text.[index]; scan (index + 1))
    in
    scan 0; Buffer.contents buffer

let data_constant data =
  let rendered =
    Format.asprintf "%a" Cabol_uplc.Uplc_pp.pp_constant
      (Cabol_uplc.Uplc_ast.Data data)
  in
  List.fold_left
    (fun text (lower, upper) -> replace_all ~needle:lower ~replacement:upper text)
    rendered
    ["(constr ", "(Constr "; "(map [", "(Map ["; "(list [", "(List [";
     "(i ", "(I "; "(b #", "(B #"]

let parse_cost_line line =
  let line_length = String.length line in
  let index = ref 0 in
  let fail () = raise Exit in
  let is_horizontal_space = function
    | ' ' | '\t' | '\r' -> true
    | _ -> false
  in
  let skip_horizontal_space () =
    while
      !index < line_length && is_horizontal_space line.[!index]
    do
      incr index
    done
  in
  let expect_char expected =
    skip_horizontal_space ();
    if !index >= line_length || line.[!index] <> expected then fail ();
    incr index
  in
  let expect_literal expected =
    skip_horizontal_space ();
    let expected_length = String.length expected in
    if
      !index + expected_length > line_length
      || String.sub line !index expected_length <> expected
    then fail ();
    index := !index + expected_length
  in
  let positive_decimal () =
    skip_horizontal_space ();
    let value = ref 0 in
    let saw_digit = ref false in
    let overflow = ref false in
    while
      !index < line_length
      && line.[!index] >= '0'
      && line.[!index] <= '9'
    do
      saw_digit := true;
      let digit = Char.code line.[!index] - Char.code '0' in
      if !value > (max_int - digit) / 10 then overflow := true
      else if not !overflow then value := (!value * 10) + digit;
      incr index
    done;
    if not !saw_digit || !overflow || !value <= 0 then fail ();
    !value
  in
  try
    expect_char '(';
    expect_char '{';
    expect_literal "cpu";
    expect_char ':';
    let cpu = positive_decimal () in
    expect_char '|';
    expect_literal "mem";
    expect_char ':';
    let memory = positive_decimal () in
    expect_char '}';
    expect_char ')';
    skip_horizontal_space ();
    if !index <> line_length then fail ();
    Some { cpu; memory }
  with Exit -> None

let parse_cost text =
  let rec find = function
    | [] -> None
    | line :: rest ->
        (match parse_cost_line line with
         | Some cost -> Some cost
         | None -> find rest)
  in
  find (List.rev (String.split_on_char '\n' text))

let cost_measure uplc_text data =
  let argument = data_constant data in
  match run_pluc ~arguments:["--costs-stdout"; "--arg"; argument] uplc_text with
  | Error reason -> Cost_unavailable reason
  | Ok capture when status_code capture.status <> 0 ->
      Cost_unavailable
        (Printf.sprintf "pluc cost measurement exited %d: %s"
           (status_code capture.status) (String.trim capture.stderr))
  | Ok capture ->
      (match parse_cost capture.stdout with
       | Some cost -> Measured cost
       | None -> Cost_unavailable "pluc emitted no positive cpu/mem cost line")
