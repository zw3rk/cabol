type process_status =
  | Process_exited of int
  | Process_signaled of int
  | Process_unavailable of string
  | Process_output_limit of string

type process_result = {
  status : process_status;
  stdout : (bytes, string) result;
  stderr : (bytes, string) result;
  timed_out : bool;
}

val run :
  ?timeout_seconds:float -> command:string -> string array -> process_result

val status_description : process_status -> string
