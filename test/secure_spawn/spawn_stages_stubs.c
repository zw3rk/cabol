#ifdef __APPLE__
#define _DARWIN_C_SOURCE
#else
#define _GNU_SOURCE
#endif
#include <errno.h>
#include <signal.h>
#include <spawn.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

/* Deterministic OS observations in this test binary only. Include the actual
   production implementation below; no production hook or fake PID is exposed. */
static int scenario;
static int waits;
static int kills;
static int reaps;
static int sleeps;
static int sleep_eintrs;
static const pid_t child = 424242;

static int
test_spawn(pid_t *pid, const char *program,
    const posix_spawn_file_actions_t *actions,
    const posix_spawnattr_t *attributes, char *const argv[], char *const env[])
{
  (void)program; (void)actions; (void)attributes; (void)argv; (void)env;
  if (scenario == 1) { return ESRCH; }
  *pid = child;
  return 0;
}

static pid_t
test_session(pid_t pid)
{
  (void)pid;
  if (scenario == 0 || scenario == 6) { return child; }
  if (scenario == 4) { return child + 1; }
  /* Scenarios 9 and 10 are the mixed-error orders: a definitive EPERM on one
     query paired with ESRCH on the other must fail fast with EPERM. */
  errno = (scenario == 7 || scenario == 9) ? EPERM : ESRCH;
  return -1;
}

static pid_t
test_group(pid_t pid)
{
  (void)pid;
  if (scenario == 0 || scenario == 7) { return child; }
  if (scenario == 4) { return child + 1; }
  errno = scenario == 10 ? EPERM : ESRCH;
  return -1;
}

static int
test_waitid(idtype_t type, id_t pid, siginfo_t *info, int options)
{
  ++waits;
  if (type != P_PID || pid != (id_t)child
      || options != (WEXITED | WNOHANG | WNOWAIT)) { _exit(90); }
  if (scenario == 5) { errno = EINTR; return -1; }
  /* Scenario 11 is a permanent wait failure: ECHILD must fail fast with that
     error instead of consuming the observation budget. */
  if (scenario == 11) { errno = ECHILD; return -1; }
  (void)memset(info, 0, sizeof(*info));
  /* Scenario 8 is the quick-exit race: session/group queries answer ESRCH
     while the exit is not yet reported (si_pid 0), then the exit becomes
     observable.  The bounded retry must confirm the child without reaping.
     Scenario 12 is the same shape with interrupted spacing sleeps. */
  if (scenario == 8 && waits < 4) { return 0; }
  if (scenario == 12 && waits < 3) { return 0; }
  if (scenario == 3 || scenario == 8 || scenario == 12) {
    info->si_pid = child; info->si_code = CLD_EXITED;
  }
  return 0;
}

/* Deterministic spacing-sleep observations: inject scripted EINTRs reporting
   the full remainder, so the production remainder handling is exercised
   without signals. Scenario 13 leaves the budget huge to prove the
   per-round resumption cap bounds a sleep EINTR storm. */
static int
test_nanosleep(const struct timespec *requested, struct timespec *remaining)
{
  struct timespec wanted;
  if (requested == NULL
      || requested->tv_sec != 0 || requested->tv_nsec != 1000000L) { _exit(93); }
  ++sleeps;
  wanted = *requested;
  if (sleep_eintrs > 0) {
    --sleep_eintrs;
    errno = EINTR;
    if (remaining != NULL) { *remaining = wanted; }
    return -1;
  }
  return 0;
}

static int
test_kill(pid_t pid, int signal_number)
{
  if (pid != child || signal_number != SIGKILL) { _exit(91); }
  ++kills;
  return 0;
}

static pid_t
test_waitpid(pid_t pid, int *status, int options)
{
  if (pid != child || status != NULL || options != 0) { _exit(92); }
  ++reaps;
  return child;
}

#define posix_spawn test_spawn
#define getsid test_session
#define getpgid test_group
#define waitid test_waitid
#define kill test_kill
#define waitpid test_waitpid
#define nanosleep test_nanosleep
#include "secure_os_stubs.c"

CAMLprim value
cabol_test_spawn_scenario(value number)
{
  scenario = Int_val(number);
  waits = 0; kills = 0; reaps = 0;
  sleeps = 0; sleep_eintrs = 0;
  return Val_unit;
}

CAMLprim value
cabol_test_spawn_sleep_eintrs(value budget)
{
  sleep_eintrs = Int_val(budget);
  return Val_unit;
}

CAMLprim value
cabol_test_spawn_sleep_count(value unit)
{
  (void)unit;
  return Val_int(sleeps);
}

CAMLprim value
cabol_test_spawn_counts(value unit)
{
  CAMLparam1(unit);
  CAMLlocal1(result);
  result = caml_alloc_tuple(3);
  Store_field(result, 0, Val_int(waits));
  Store_field(result, 1, Val_int(kills));
  Store_field(result, 2, Val_int(reaps));
  CAMLreturn(result);
}
