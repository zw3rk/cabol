/* Real production implementation: no OS interception in this binary, so the
   test below exercises the actual posix_spawn/getsid/getpgid/waitid path. */
#include "secure_os_stubs.c"

CAMLprim value
cabol_test_spawn_live_ids(value pid_value)
{
  CAMLparam1(pid_value);
  CAMLlocal1(result);
  pid_t session;
  pid_t group;
  session = getsid((pid_t)Int_val(pid_value));
  if (session < 0) {
    caml_uerror("getsid", Nothing);
  }
  group = getpgid((pid_t)Int_val(pid_value));
  if (group < 0) {
    caml_uerror("getpgid", Nothing);
  }
  result = caml_alloc_tuple(2);
  Store_field(result, 0, Val_int(session));
  Store_field(result, 1, Val_int(group));
  CAMLreturn(result);
}
