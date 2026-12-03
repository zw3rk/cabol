#ifdef __APPLE__
#define _DARWIN_C_SOURCE
#else
#define _GNU_SOURCE
#endif

#include <caml/alloc.h>
#include <caml/fail.h>
#include <caml/memory.h>
#include <caml/mlvalues.h>
#include <caml/unixsupport.h>

#include <errno.h>
#include <dirent.h>
#include <fcntl.h>
#include <limits.h>
#include <signal.h>
#include <spawn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#ifdef __APPLE__
#include <sys/sysctl.h>
#elif defined(__linux__)
#include <sys/syscall.h>
#ifndef RENAME_NOREPLACE
#define RENAME_NOREPLACE (1U << 0)
#endif
#endif

static void
free_pointer_array(char **values)
{
  free(values);
}

static char **
ocaml_string_array(value source)
{
  mlsize_t index;
  mlsize_t count = Wosize_val(source);
  char **result = calloc((size_t)count + 1U, sizeof(char *));
  if (result == NULL) {
    return NULL;
  }
  for (index = 0; index < count; ++index) {
    value item = Field(source, index);
    result[index] = (char *)String_val(item);
  }
  return result;
}

static int
add_close_action(posix_spawn_file_actions_t *actions, int fd)
{
  if (fd <= STDERR_FILENO) {
    return 0;
  }
  return posix_spawn_file_actions_addclose(actions, fd);
}

struct spawned_session_observation {
  pid_t pid;
  pid_t session;
  pid_t group;
  int session_error;
  int group_error;
  int wait_checked;
  int wait_result;
  int wait_error;
  pid_t wait_pid;
  int attempts;
};

/* Bounded retry for the quick-exit race below: at most
   CABOL_SPAWN_CONFIRM_ATTEMPTS observation rounds, requesting
   CABOL_SPAWN_CONFIRM_DELAY_NS of spacing between rounds (at most 99
   requested 1 ms spacings). This bounds the attempt count and the requested
   sleep budget; it is not a wall-clock guarantee, since scheduling delay can
   stretch the elapsed time. Definitive answers fail fast without consuming
   the budget: a non-ESRCH session/group error, or a permanent waitid error,
   returns immediately. */
#define CABOL_SPAWN_CONFIRM_ATTEMPTS 100
#define CABOL_SPAWN_CONFIRM_DELAY_NS 1000000L
/* At most this many EINTR resumptions complete one round's spacing sleep
   from its remainder: signals can delay a round but never trap it in an
   unbounded sleep loop. */
#define CABOL_SPAWN_CONFIRM_SLEEP_RESUMPTIONS 8

static void
spawn_confirm_delay(void)
{
  struct timespec remaining;
  int resumptions;
  remaining.tv_sec = 0;
  remaining.tv_nsec = CABOL_SPAWN_CONFIRM_DELAY_NS;
  for (resumptions = 0;; ++resumptions) {
    struct timespec leftover;
    if (nanosleep(&remaining, &leftover) == 0) {
      return;
    }
    if (errno != EINTR) {
      /* Unreachable with the fixed 1 ms argument (EINVAL/EFAULT cannot
         occur); end this round's spacing explicitly rather than retrying a
         sleep that cannot proceed. */
      return;
    }
    if (resumptions >= CABOL_SPAWN_CONFIRM_SLEEP_RESUMPTIONS) {
      return;
    }
    remaining = leftover;
  }
}

static int
confirm_spawned_session(pid_t pid, struct spawned_session_observation *observed)
{
  pid_t session = -1;
  pid_t group = -1;
  int session_error = 0;
  int group_error = 0;
  int attempt;

  observed->pid = pid;
  observed->attempts = 0;
  for (attempt = 1; attempt <= CABOL_SPAWN_CONFIRM_ATTEMPTS; ++attempt) {
    siginfo_t information;
    int gone;

    observed->attempts = attempt;
    errno = 0;
    session = getsid(pid);
    session_error = errno;
    errno = 0;
    group = getpgid(pid);
    group_error = errno;
    observed->session = session;
    observed->group = group;
    observed->session_error = session_error;
    observed->group_error = group_error;
    if (session == pid && group == pid) {
      return 0;
    }

    /* Darwin can stop exposing session/group queries as soon as a short-lived
       child becomes a zombie, before the exit is observable through waitid.
       A successful POSIX_SPAWN_SETSID action plus an exact non-reaping exit
       observation still proves that this spawned PID completed after its
       private-session birth, and preserves the later reap.  Re-query both the
       session/group and the exit observation each round: the child may still
       be alive in our session (never accept that), or its exit may simply
       not be reported yet. */
    /* A definitive query answer fails fast even when the other query reports
       ESRCH: only ESRCH (possibly already exited) justifies another
       observation round. */
    if (session < 0 && session_error != 0 && session_error != ESRCH) {
      return session_error;
    }
    if (group < 0 && group_error != 0 && group_error != ESRCH) {
      return group_error;
    }
    gone = (session < 0 && session_error == ESRCH)
        || (group < 0 && group_error == ESRCH);
    if (gone == 0) {
      break;
    }
    (void)memset(&information, 0, sizeof(information));
    observed->wait_checked = 1;
    errno = 0;
    observed->wait_result = waitid(P_PID, (id_t)pid, &information,
        WEXITED | WNOHANG | WNOWAIT);
    observed->wait_error = errno;
    observed->wait_pid = information.si_pid;
    if (observed->wait_result == 0 && information.si_pid == pid) {
      return 0;
    }
    if (observed->wait_result != 0 && observed->wait_error != EINTR) {
      /* A permanent waitid failure (for example ECHILD: no longer our child)
         can never become an exit proof; return it at once with the
         observation fields kept. EINTR is transient: take the next
         observation round, bounded by the attempt budget above. */
      return observed->wait_error;
    }
    if (attempt < CABOL_SPAWN_CONFIRM_ATTEMPTS) {
      spawn_confirm_delay();
    }
  }
  if (session < 0 && session_error != 0) {
    return session_error;
  }
  if (group < 0 && group_error != 0) {
    return group_error;
  }
  return EPERM;
}

static int
spawn_session_impl(const char *program, const char *cwd, char **argv,
    char **environment, const int *descriptors, size_t descriptor_count,
    int stdout_descriptor, int stderr_descriptor, int use_dev_null,
    pid_t *spawned_pid, const char **operation,
    struct spawned_session_observation *observed)
{
  posix_spawn_file_actions_t actions;
  posix_spawnattr_t attributes;
  sigset_t child_mask;
  sigset_t defaults;
  pid_t pid = -1;
  int actions_ready = 0;
  int attributes_ready = 0;
  int result = 0;
  size_t index;
  short flags = POSIX_SPAWN_SETSIGDEF | POSIX_SPAWN_SETSIGMASK
      | POSIX_SPAWN_SETSID;

#ifdef POSIX_SPAWN_CLOEXEC_DEFAULT
  flags = (short)(flags | POSIX_SPAWN_CLOEXEC_DEFAULT);
#endif

  *operation = "posix_spawn_file_actions_init";
  result = posix_spawn_file_actions_init(&actions);
  if (result != 0) {
    goto cleanup;
  }
  actions_ready = 1;
  *operation = "posix_spawnattr_init";
  result = posix_spawnattr_init(&attributes);
  if (result != 0) {
    goto cleanup;
  }
  attributes_ready = 1;

  *operation = "posix_spawn_file_actions_addchdir_np";
  result = posix_spawn_file_actions_addchdir_np(&actions,
      cwd);
  if (result != 0) {
    goto cleanup;
  }
  if (use_dev_null != 0) {
    *operation = "posix_spawn_file_actions_addopen";
    result = posix_spawn_file_actions_addopen(&actions, STDIN_FILENO,
        "/dev/null", O_RDONLY, 0);
    if (result != 0) {
      goto cleanup;
    }
  }
  *operation = "posix_spawn_file_actions_adddup2";
  result = posix_spawn_file_actions_adddup2(&actions, stdout_descriptor,
      STDOUT_FILENO);
  if (result != 0) {
    goto cleanup;
  }
  *operation = "posix_spawn_file_actions_adddup2";
  result = posix_spawn_file_actions_adddup2(&actions, stderr_descriptor,
      STDERR_FILENO);
  if (result != 0) {
    goto cleanup;
  }
  for (index = 0U; index < descriptor_count; ++index) {
    *operation = "posix_spawn_file_actions_addclose";
    result = add_close_action(&actions, descriptors[index]);
    if (result != 0) {
      goto cleanup;
    }
  }
#if defined(__linux__) && defined(__GLIBC__)
  *operation = "posix_spawn_file_actions_addclosefrom_np";
  result = posix_spawn_file_actions_addclosefrom_np(&actions,
      STDERR_FILENO + 1);
  if (result != 0) {
    goto cleanup;
  }
#elif defined(__linux__)
  {
    DIR *fd_dir = opendir("/proc/self/fd");
    if (fd_dir != NULL) {
      int dir_fd = dirfd(fd_dir);
      struct dirent *entry;
      while ((entry = readdir(fd_dir)) != NULL) {
        char *end = NULL;
        long fd_num = strtol(entry->d_name, &end, 10);
        if (end != entry->d_name && *end == '\0'
            && fd_num > STDERR_FILENO && fd_num != dir_fd
            && fd_num <= INT_MAX) {
          *operation = "posix_spawn_file_actions_addclose";
          result = add_close_action(&actions, (int)fd_num);
          if (result != 0) {
            closedir(fd_dir);
            goto cleanup;
          }
        }
      }
      closedir(fd_dir);
    }
  }
#endif

  (void)sigemptyset(&child_mask);
  (void)sigemptyset(&defaults);
  (void)sigaddset(&defaults, SIGHUP);
  (void)sigaddset(&defaults, SIGINT);
  (void)sigaddset(&defaults, SIGTERM);
  *operation = "posix_spawnattr_setsigmask";
  result = posix_spawnattr_setsigmask(&attributes, &child_mask);
  if (result != 0) {
    goto cleanup;
  }
  *operation = "posix_spawnattr_setsigdefault";
  result = posix_spawnattr_setsigdefault(&attributes, &defaults);
  if (result != 0) {
    goto cleanup;
  }
  *operation = "posix_spawnattr_setflags";
  result = posix_spawnattr_setflags(&attributes, flags);
  if (result != 0) {
    goto cleanup;
  }
  *operation = "posix_spawn";
  result = posix_spawn(&pid, program, &actions, &attributes, argv,
      environment);

cleanup:
  if (attributes_ready != 0) {
    (void)posix_spawnattr_destroy(&attributes);
  }
  if (actions_ready != 0) {
    (void)posix_spawn_file_actions_destroy(&actions);
  }
  if (result == 0) {
    *operation = "confirm_spawned_session";
    result = confirm_spawned_session(pid, observed);
    if (result != 0) {
      (void)kill(pid, SIGKILL);
      for (;;) {
        if (waitpid(pid, NULL, 0) >= 0 || errno != EINTR) {
          break;
        }
      }
    }
  }
  if (result == 0) {
    *spawned_pid = pid;
  }
  return result;
}

/* Request record fields: program, cwd, argv, environment, close descriptors,
   stdout descriptor, stderr descriptor, dev-null stdin flag. */
CAMLprim value
cabol_secure_os_spawn_session(value request_value)
{
  CAMLparam1(request_value);
  value program_value = Field(request_value, 0);
  value cwd_value = Field(request_value, 1);
  value argv_value = Field(request_value, 2);
  value environment_value = Field(request_value, 3);
  value descriptors_value = Field(request_value, 4);
  char **argv = NULL;
  char **environment = NULL;
  int *descriptors = NULL;
  size_t descriptor_count = (size_t)Wosize_val(descriptors_value);
  size_t index;
  pid_t pid = -1;
  int result;
  const char *operation = "posix_spawn";
  struct spawned_session_observation observed = {0};
  char confirmation_detail[384];
  if (Wosize_val(argv_value) == 0) {
    caml_invalid_argument("Secure_os argv is empty");
  }
  descriptors = calloc(descriptor_count == 0U ? 1U : descriptor_count,
      sizeof(int));
  if (descriptors == NULL) {
    caml_raise_out_of_memory();
  }
  for (index = 0U; index < descriptor_count; ++index) {
    descriptors[index] = Int_val(Field(descriptors_value, index));
  }
  argv = ocaml_string_array(argv_value);
  if (argv == NULL) {
    free(descriptors);
    caml_raise_out_of_memory();
  }
  environment = ocaml_string_array(environment_value);
  if (environment == NULL) {
    free_pointer_array(argv);
    free(descriptors);
    caml_raise_out_of_memory();
  }
  result = spawn_session_impl(String_val(program_value), String_val(cwd_value),
      argv, environment, descriptors, descriptor_count,
      Int_val(Field(request_value, 5)), Int_val(Field(request_value, 6)),
      Bool_val(Field(request_value, 7)), &pid, &operation, &observed);
  free_pointer_array(environment);
  free_pointer_array(argv);
  free(descriptors);
  if (result != 0) {
    if (strcmp(operation, "confirm_spawned_session") == 0) {
      int length = snprintf(confirmation_detail, sizeof(confirmation_detail),
          "confirm_spawned_session[pid=%ld;sid=%ld;sid_errno=%d;pgid=%ld;pgid_errno=%d;"
          "wait_checked=%d;waitid=%d;wait_errno=%d;wait_pid=%ld;attempts=%d]",
          (long)observed.pid, (long)observed.session, observed.session_error,
          (long)observed.group, observed.group_error, observed.wait_checked,
          observed.wait_result, observed.wait_error, (long)observed.wait_pid,
          observed.attempts);
      if (length >= 0 && (size_t)length < sizeof(confirmation_detail)) {
        operation = confirmation_detail;
      }
    }
    errno = result;
    caml_uerror(operation, program_value);
  }
  CAMLreturn(Val_int(pid));
}

CAMLprim value
cabol_secure_os_monotonic_seconds(value unit)
{
  struct timespec now;
  (void)unit;
  if (clock_gettime(CLOCK_MONOTONIC, &now) != 0) {
    caml_failwith("clock_gettime(CLOCK_MONOTONIC) failed");
  }
  return caml_copy_double((double)now.tv_sec + ((double)now.tv_nsec / 1000000000.0));
}

CAMLprim value
cabol_secure_os_process_group(value unit)
{
  (void)unit;
  return Val_int(getpgrp());
}

CAMLprim value
cabol_secure_os_session_id(value unit)
{
  pid_t session;
  (void)unit;
  session = getsid(0);
  if (session < 0) {
    caml_uerror("getsid", Nothing);
  }
  return Val_int(session);
}

CAMLprim value
cabol_secure_os_waitid_nohang(value pid_value)
{
  CAMLparam1(pid_value);
  siginfo_t information;
  int encoded;
  (void)memset(&information, 0, sizeof(information));
  if (waitid(P_PID, (id_t)Int_val(pid_value), &information,
        WEXITED | WNOHANG | WNOWAIT) != 0) {
    caml_uerror("waitid", Nothing);
  }
  if (information.si_pid == 0) {
    CAMLreturn(Val_int(0));
  }
  if (information.si_code == CLD_EXITED) {
    encoded = 1 + information.si_status;
  } else if (information.si_code == CLD_KILLED
      || information.si_code == CLD_DUMPED) {
    encoded = 257 + information.si_status;
  } else {
    errno = ECHILD;
    caml_uerror("waitid-status", Nothing);
  }
  CAMLreturn(Val_int(encoded));
}

#ifdef __APPLE__
static int
count_group_others(pid_t group, pid_t excluded)
{
  int mib[4] = { CTL_KERN, KERN_PROC, KERN_PROC_PGRP, (int)group };
  struct kinfo_proc *processes = NULL;
  size_t size = 0;
  size_t count;
  size_t index;
  int others = 0;
  if (sysctl(mib, 4, NULL, &size, NULL, 0) != 0) {
    return -1;
  }
  if (size == 0) {
    return 0;
  }
  processes = malloc(size);
  if (processes == NULL) {
    errno = ENOMEM;
    return -1;
  }
  if (sysctl(mib, 4, processes, &size, NULL, 0) != 0) {
    free(processes);
    return -1;
  }
  count = size / sizeof(struct kinfo_proc);
  for (index = 0; index < count; ++index) {
    if (processes[index].kp_proc.p_pid != excluded) {
      ++others;
    }
  }
  free(processes);
  return others;
}
#elif defined(__linux__)
static int
count_group_others(pid_t group, pid_t excluded)
{
  DIR *directory = opendir("/proc");
  struct dirent *entry;
  int others = 0;
  if (directory == NULL) {
    return -1;
  }
  for (;;) {
    char *end = NULL;
    long candidate;
    char path[64];
    char line[4096];
    char state;
    long parent;
    long process_group;
    char *after_name;
    FILE *stream;
    errno = 0;
    entry = readdir(directory);
    if (entry == NULL) {
      if (errno != 0) {
        int saved = errno;
        (void)closedir(directory);
        errno = saved;
        return -1;
      }
      break;
    }
    candidate = strtol(entry->d_name, &end, 10);
    if (entry->d_name[0] == '\0' || end == NULL || *end != '\0'
        || candidate <= 0 || candidate == (long)excluded) {
      continue;
    }
    if (snprintf(path, sizeof(path), "/proc/%ld/stat", candidate)
        < 0) {
      continue;
    }
    stream = fopen(path, "r");
    if (stream == NULL) {
      continue;
    }
    if (fgets(line, sizeof(line), stream) == NULL) {
      (void)fclose(stream);
      continue;
    }
    (void)fclose(stream);
    after_name = strrchr(line, ')');
    if (after_name == NULL
        || sscanf(after_name + 1, " %c %ld %ld", &state, &parent,
             &process_group) != 3) {
      continue;
    }
    (void)state;
    (void)parent;
    if (process_group == (long)group) {
      ++others;
    }
  }
  if (closedir(directory) != 0) {
    return -1;
  }
  return others;
}
#else
static int
count_group_others(pid_t group, pid_t excluded)
{
  (void)group;
  (void)excluded;
  errno = ENOTSUP;
  return -1;
}
#endif

CAMLprim value
cabol_secure_os_group_other_count(value group_value, value excluded_value)
{
  CAMLparam2(group_value, excluded_value);
  int count = count_group_others((pid_t)Int_val(group_value),
      (pid_t)Int_val(excluded_value));
  if (count < 0) {
    caml_uerror("group-enumeration", Nothing);
  }
  CAMLreturn(Val_int(count));
}

CAMLprim value
cabol_secure_os_open_directory_nofollow(value path_value)
{
  CAMLparam1(path_value);
  int descriptor;
  if (memchr(String_val(path_value), '\0',
        (size_t)caml_string_length(path_value)) != NULL) {
    caml_invalid_argument("Driver_d2 directory path contains NUL");
  }
  descriptor = open(String_val(path_value),
      O_RDONLY | O_DIRECTORY | O_CLOEXEC | O_NOFOLLOW);
  if (descriptor < 0) {
    caml_uerror("open-directory", path_value);
  }
  CAMLreturn(Val_int(descriptor));
}

static int
open_entry_at_nofollow(int directory, const char *leaf, int require_regular)
{
  int descriptor = openat(directory, leaf,
      O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK | O_NOCTTY);
  if (descriptor < 0) {
    return -1;
  }
  if (require_regular != 0) {
    struct stat information;
    int stat_result = fstat(descriptor, &information);
    if (stat_result != 0 || !S_ISREG(information.st_mode)) {
      int saved = stat_result != 0 ? errno : EINVAL;
      (void)close(descriptor);
      errno = saved;
      return -1;
    }
  }
  return descriptor;
}

static void
validate_entry_leaf(value leaf_value)
{
  const char *leaf = String_val(leaf_value);
  size_t length = (size_t)caml_string_length(leaf_value);
  if (memchr(leaf, '\0', length) != NULL) {
    caml_invalid_argument("Secure_os entry leaf contains NUL");
  }
}

CAMLprim value
cabol_secure_os_open_regular_at_nofollow(value directory_value,
    value leaf_value)
{
  CAMLparam2(directory_value, leaf_value);
  int descriptor;
  validate_entry_leaf(leaf_value);
  descriptor = open_entry_at_nofollow(Int_val(directory_value),
      String_val(leaf_value), 1);
  if (descriptor < 0) {
    caml_uerror("openat-regular", leaf_value);
  }
  CAMLreturn(Val_int(descriptor));
}

CAMLprim value
cabol_secure_os_open_entry_at_nofollow(value directory_value,
    value leaf_value)
{
  CAMLparam2(directory_value, leaf_value);
  int descriptor;
  validate_entry_leaf(leaf_value);
  descriptor = open_entry_at_nofollow(Int_val(directory_value),
      String_val(leaf_value), 0);
  if (descriptor < 0) {
    caml_uerror("openat", leaf_value);
  }
  CAMLreturn(Val_int(descriptor));
}

CAMLprim value
cabol_secure_os_unlinkat(value directory_value, value leaf_value,
    value directory_flag_value)
{
  CAMLparam3(directory_value, leaf_value, directory_flag_value);
  int flags = Bool_val(directory_flag_value) ? AT_REMOVEDIR : 0;
  if (memchr(String_val(leaf_value), '\0',
        (size_t)caml_string_length(leaf_value)) != NULL) {
    caml_invalid_argument("Driver_d2 cleanup leaf contains NUL");
  }
  if (unlinkat(Int_val(directory_value), String_val(leaf_value), flags) != 0) {
    caml_uerror("unlinkat", leaf_value);
  }
  CAMLreturn(Val_unit);
}

CAMLprim value
cabol_secure_os_entry_matches_descriptor(value parent_value,
    value leaf_value, value descriptor_value)
{
  CAMLparam3(parent_value, leaf_value, descriptor_value);
  struct stat entry;
  struct stat opened;
  if (memchr(String_val(leaf_value), '\0',
        (size_t)caml_string_length(leaf_value)) != NULL) {
    caml_invalid_argument("Driver_d2 identity leaf contains NUL");
  }
  if (fstatat(Int_val(parent_value), String_val(leaf_value), &entry,
        AT_SYMLINK_NOFOLLOW) != 0) {
    caml_uerror("fstatat", leaf_value);
  }
  if (fstat(Int_val(descriptor_value), &opened) != 0) {
    caml_uerror("fstat", Nothing);
  }
  CAMLreturn(Val_bool(entry.st_dev == opened.st_dev
      && entry.st_ino == opened.st_ino
      && (entry.st_mode & S_IFMT) == (opened.st_mode & S_IFMT)));
}

CAMLprim value
cabol_secure_os_open_directory_at_nofollow(value parent_value,
    value leaf_value)
{
  CAMLparam2(parent_value, leaf_value);
  const char *leaf = String_val(leaf_value);
  int descriptor;
  validate_entry_leaf(leaf_value);
  descriptor = openat(Int_val(parent_value), leaf,
      O_RDONLY | O_DIRECTORY | O_CLOEXEC | O_NOFOLLOW);
  if (descriptor < 0) {
    caml_uerror("openat-directory", leaf_value);
  }
  CAMLreturn(Val_int(descriptor));
}

CAMLprim value
cabol_secure_os_entry_exists_at(value parent_value, value leaf_value)
{
  CAMLparam2(parent_value, leaf_value);
  const char *leaf = String_val(leaf_value);
  struct stat entry;
  validate_entry_leaf(leaf_value);
  if (fstatat(Int_val(parent_value), leaf, &entry, AT_SYMLINK_NOFOLLOW) == 0) {
    CAMLreturn(Val_true);
  }
  if (errno == ENOENT) {
    CAMLreturn(Val_false);
  }
  caml_uerror("fstatat", leaf_value);
}

CAMLprim value
cabol_secure_os_list_directory(value descriptor_value)
{
  CAMLparam1(descriptor_value);
  CAMLlocal2(result, item);
  DIR *directory;
  struct dirent *entry;
  char **names = NULL;
  size_t count = 0U;
  size_t capacity = 0U;
  size_t index;
  int duplicate = dup(Int_val(descriptor_value));
  int saved_errno;

  if (duplicate < 0) {
    caml_uerror("dup-directory", Nothing);
  }
  if (fcntl(duplicate, F_SETFD, FD_CLOEXEC) != 0) {
    saved_errno = errno;
    (void)close(duplicate);
    errno = saved_errno;
    caml_uerror("fcntl-directory", Nothing);
  }
  directory = fdopendir(duplicate);
  if (directory == NULL) {
    saved_errno = errno;
    (void)close(duplicate);
    errno = saved_errno;
    caml_uerror("fdopendir", Nothing);
  }

  rewinddir(directory);
  errno = 0;
  while ((entry = readdir(directory)) != NULL) {
    char *copy;
    char **grown;
    size_t length;
    if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0) {
      continue;
    }
    if (count == capacity) {
      size_t next = capacity == 0U ? 16U : capacity * 2U;
      if (next < capacity || next > SIZE_MAX / sizeof(char *)) {
        errno = ENOMEM;
        break;
      }
      grown = realloc(names, next * sizeof(char *));
      if (grown == NULL) {
        errno = ENOMEM;
        break;
      }
      names = grown;
      capacity = next;
    }
    length = strlen(entry->d_name);
    copy = malloc(length + 1U);
    if (copy == NULL) {
      errno = ENOMEM;
      break;
    }
    memcpy(copy, entry->d_name, length + 1U);
    names[count++] = copy;
    errno = 0;
  }
  saved_errno = errno;
  rewinddir(directory);
  if (closedir(directory) != 0 && saved_errno == 0) {
    saved_errno = errno;
  }
  if (saved_errno != 0) {
    for (index = 0U; index < count; ++index) {
      free(names[index]);
    }
    free(names);
    errno = saved_errno;
    caml_uerror("readdir", Nothing);
  }

  result = caml_alloc((mlsize_t)count, 0);
  for (index = 0U; index < count; ++index) {
    item = caml_copy_string(names[index]);
    Store_field(result, index, item);
    free(names[index]);
  }
  free(names);
  CAMLreturn(result);
}

static value
stat_value(const struct stat *information)
{
  CAMLparam0();
  CAMLlocal1(result);
  int kind;
  if (S_ISREG(information->st_mode)) {
    kind = 0;
  } else if (S_ISDIR(information->st_mode)) {
    kind = 1;
  } else {
    kind = 2;
  }
  result = caml_alloc_tuple(8);
  Store_field(result, 0, Val_int(kind));
  Store_field(result, 1, Val_long((intnat)information->st_dev));
  Store_field(result, 2, Val_long((intnat)information->st_ino));
  Store_field(result, 3, Val_long((intnat)information->st_uid));
  Store_field(result, 4, Val_long((intnat)(information->st_mode & 07777)));
  Store_field(result, 5, Val_long((intnat)information->st_nlink));
  Store_field(result, 6, Val_long((intnat)information->st_size));
  Store_field(result, 7, Val_long((intnat)information->st_gid));
  CAMLreturn(result);
}

CAMLprim value
cabol_secure_os_descriptor_info(value descriptor_value)
{
  CAMLparam1(descriptor_value);
  struct stat information;
  if (fstat(Int_val(descriptor_value), &information) != 0) {
    caml_uerror("fstat", Nothing);
  }
  CAMLreturn(stat_value(&information));
}

CAMLprim value
cabol_secure_os_entry_info_at(value parent_value, value leaf_value)
{
  CAMLparam2(parent_value, leaf_value);
  const char *leaf = String_val(leaf_value);
  struct stat information;
  validate_entry_leaf(leaf_value);
  if (fstatat(Int_val(parent_value), leaf, &information,
        AT_SYMLINK_NOFOLLOW) != 0) {
    caml_uerror("fstatat", leaf_value);
  }
  CAMLreturn(stat_value(&information));
}

CAMLprim value
cabol_secure_os_open_exclusive_regular_at_mode(value parent_value,
    value leaf_value, value mode_value)
{
  CAMLparam3(parent_value, leaf_value, mode_value);
  const char *leaf = String_val(leaf_value);
  int descriptor;
  validate_entry_leaf(leaf_value);
  descriptor = openat(Int_val(parent_value), leaf,
      O_RDWR | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW | O_NOCTTY,
      (mode_t)Int_val(mode_value));
  if (descriptor < 0) {
    caml_uerror("openat-create", leaf_value);
  }
  CAMLreturn(Val_int(descriptor));
}

CAMLprim value
cabol_secure_os_open_lock_at(value parent_value, value leaf_value,
    value mode_value)
{
  CAMLparam3(parent_value, leaf_value, mode_value);
  const char *leaf = String_val(leaf_value);
  int descriptor;
  struct stat information;
  int stat_result;
  int saved_errno;
  validate_entry_leaf(leaf_value);
  descriptor = openat(Int_val(parent_value), leaf,
      O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK | O_NOCTTY,
      (mode_t)Int_val(mode_value));
  if (descriptor < 0) {
    caml_uerror("openat-lock", leaf_value);
  }
  stat_result = fstat(descriptor, &information);
  if (stat_result != 0 || !S_ISREG(information.st_mode)) {
    saved_errno = stat_result != 0 ? errno : EINVAL;
    (void)close(descriptor);
    errno = saved_errno;
    caml_uerror("openat-lock", leaf_value);
  }
  CAMLreturn(Val_int(descriptor));
}

CAMLprim value
cabol_secure_os_mkdirat_mode(value parent_value, value leaf_value,
    value mode_value)
{
  CAMLparam3(parent_value, leaf_value, mode_value);
  const char *leaf = String_val(leaf_value);
  validate_entry_leaf(leaf_value);
  if (mkdirat(Int_val(parent_value), leaf, (mode_t)Int_val(mode_value)) != 0) {
    caml_uerror("mkdirat", leaf_value);
  }
  CAMLreturn(Val_unit);
}

CAMLprim value
cabol_secure_os_fchmod(value descriptor_value, value mode_value)
{
  CAMLparam2(descriptor_value, mode_value);
  if (fchmod(Int_val(descriptor_value), (mode_t)Int_val(mode_value)) != 0) {
    caml_uerror("fchmod", Nothing);
  }
  CAMLreturn(Val_unit);
}

CAMLprim value
cabol_secure_os_fsync(value descriptor_value)
{
  CAMLparam1(descriptor_value);
  if (fsync(Int_val(descriptor_value)) != 0) {
    caml_uerror("fsync", Nothing);
  }
  CAMLreturn(Val_unit);
}

CAMLprim value
cabol_secure_os_renameat_replace(value source_parent_value,
    value source_value, value destination_parent_value,
    value destination_value)
{
  CAMLparam4(source_parent_value, source_value, destination_parent_value,
      destination_value);
  const char *source = String_val(source_value);
  const char *destination = String_val(destination_value);
  validate_entry_leaf(source_value);
  validate_entry_leaf(destination_value);
  if (renameat(Int_val(source_parent_value), source,
        Int_val(destination_parent_value), destination) != 0) {
    caml_uerror("renameat", destination_value);
  }
  CAMLreturn(Val_unit);
}

CAMLprim value
cabol_secure_os_renameat_noreplace_between(value source_parent_value,
    value source_value, value destination_parent_value,
    value destination_value)
{
  CAMLparam4(source_parent_value, source_value, destination_parent_value,
      destination_value);
  const char *source = String_val(source_value);
  const char *destination = String_val(destination_value);
  int result;
  validate_entry_leaf(source_value);
  validate_entry_leaf(destination_value);
#ifdef __APPLE__
  result = renameatx_np(Int_val(source_parent_value), source,
      Int_val(destination_parent_value), destination, RENAME_EXCL);
#elif defined(__linux__) && defined(SYS_renameat2)
  result = (int)syscall(SYS_renameat2, Int_val(source_parent_value), source,
      Int_val(destination_parent_value), destination, RENAME_NOREPLACE);
#else
  errno = ENOTSUP;
  result = -1;
#endif
  if (result != 0) {
    caml_uerror("renameat-noreplace", destination_value);
  }
  CAMLreturn(Val_unit);
}
