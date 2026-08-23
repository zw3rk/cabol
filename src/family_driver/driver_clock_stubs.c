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
#include <fcntl.h>
#include <signal.h>
#include <spawn.h>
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
#include <dirent.h>
#endif

static void
free_pointer_array(char **values)
{
  free(values);
}

static int
string_array_has_nul(value source)
{
  mlsize_t index;
  mlsize_t count = Wosize_val(source);
  for (index = 0; index < count; ++index) {
    value item = Field(source, index);
    mlsize_t length = caml_string_length(item);
    if (memchr(String_val(item), '\0', (size_t)length) != NULL) {
      return 1;
    }
  }
  return 0;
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

CAMLprim value
cabol_family_driver_spawn_session(value cwd_value, value argv_value,
    value environment_value, value descriptors_value, value fault_value)
{
  CAMLparam5(cwd_value, argv_value, environment_value, descriptors_value,
      fault_value);
  posix_spawn_file_actions_t actions;
  posix_spawnattr_t attributes;
  sigset_t child_mask;
  sigset_t defaults;
  char **argv = NULL;
  char **environment = NULL;
  pid_t pid = -1;
  int actions_ready = 0;
  int attributes_ready = 0;
  int result = 0;
  int index;
  int descriptors[6];
  short flags = POSIX_SPAWN_SETSIGDEF | POSIX_SPAWN_SETSIGMASK
      | POSIX_SPAWN_SETSID;

#ifdef POSIX_SPAWN_CLOEXEC_DEFAULT
  flags = (short)(flags | POSIX_SPAWN_CLOEXEC_DEFAULT);
#endif

  if (Wosize_val(argv_value) == 0) {
    caml_invalid_argument("Driver_d2 argv is empty");
  }
  if (Wosize_val(descriptors_value) != 6) {
    caml_invalid_argument("Driver_d2 descriptor vector has invalid length");
  }
  if (memchr(String_val(cwd_value), '\0',
        (size_t)caml_string_length(cwd_value)) != NULL) {
    caml_invalid_argument("Driver_d2 cwd contains NUL");
  }
  if (string_array_has_nul(argv_value) != 0) {
    caml_invalid_argument("Driver_d2 argv contains NUL");
  }
  if (string_array_has_nul(environment_value) != 0) {
    caml_invalid_argument("Driver_d2 environment contains NUL");
  }
  if (Int_val(fault_value) != 0) {
    caml_invalid_argument("Driver_d2 production spawn received a test fault");
  }
  for (index = 0; index < 6; ++index) {
    descriptors[index] = Int_val(Field(descriptors_value, index));
  }
  argv = ocaml_string_array(argv_value);
  if (argv == NULL) {
    caml_raise_out_of_memory();
  }
  environment = ocaml_string_array(environment_value);
  if (environment == NULL) {
    free_pointer_array(argv);
    caml_raise_out_of_memory();
  }

  result = posix_spawn_file_actions_init(&actions);
  if (result != 0) {
    goto cleanup;
  }
  actions_ready = 1;
  result = posix_spawnattr_init(&attributes);
  if (result != 0) {
    goto cleanup;
  }
  attributes_ready = 1;

  result = posix_spawn_file_actions_addchdir_np(&actions,
      String_val(cwd_value));
  if (result != 0) {
    goto cleanup;
  }
  result = posix_spawn_file_actions_addopen(&actions, STDIN_FILENO,
      "/dev/null", O_RDONLY, 0);
  if (result != 0) {
    goto cleanup;
  }
  result = posix_spawn_file_actions_adddup2(&actions, descriptors[1],
      STDOUT_FILENO);
  if (result != 0) {
    goto cleanup;
  }
  result = posix_spawn_file_actions_adddup2(&actions, descriptors[3],
      STDERR_FILENO);
  if (result != 0) {
    goto cleanup;
  }
  for (index = 0; index < 6; ++index) {
    result = add_close_action(&actions, descriptors[index]);
    if (result != 0) {
      goto cleanup;
    }
  }
#if defined(__linux__)
  result = posix_spawn_file_actions_addclosefrom_np(&actions,
      STDERR_FILENO + 1);
  if (result != 0) {
    goto cleanup;
  }
#endif

  if (sigprocmask(SIG_SETMASK, NULL, &child_mask) != 0) {
    result = errno;
    goto cleanup;
  }
  (void)sigdelset(&child_mask, SIGHUP);
  (void)sigdelset(&child_mask, SIGINT);
  (void)sigdelset(&child_mask, SIGTERM);
  (void)sigemptyset(&defaults);
  (void)sigaddset(&defaults, SIGHUP);
  (void)sigaddset(&defaults, SIGINT);
  (void)sigaddset(&defaults, SIGTERM);
  result = posix_spawnattr_setsigmask(&attributes, &child_mask);
  if (result != 0) {
    goto cleanup;
  }
  result = posix_spawnattr_setsigdefault(&attributes, &defaults);
  if (result != 0) {
    goto cleanup;
  }
  result = posix_spawnattr_setflags(&attributes, flags);
  if (result != 0) {
    goto cleanup;
  }
  result = posix_spawn(&pid, argv[0], &actions, &attributes, argv,
      environment);

cleanup:
  if (attributes_ready != 0) {
    (void)posix_spawnattr_destroy(&attributes);
  }
  if (actions_ready != 0) {
    (void)posix_spawn_file_actions_destroy(&actions);
  }
  free_pointer_array(environment);
  free_pointer_array(argv);
  if (result != 0) {
    errno = result;
    caml_uerror("posix_spawn", Nothing);
  }
  CAMLreturn(Val_int(pid));
}

CAMLprim value
cabol_family_driver_monotonic_seconds(value unit)
{
  struct timespec now;
  (void)unit;
  if (clock_gettime(CLOCK_MONOTONIC, &now) != 0) {
    caml_failwith("clock_gettime(CLOCK_MONOTONIC) failed");
  }
  return caml_copy_double((double)now.tv_sec + ((double)now.tv_nsec / 1000000000.0));
}

CAMLprim value
cabol_family_driver_process_group(value unit)
{
  (void)unit;
  return Val_int(getpgrp());
}

CAMLprim value
cabol_family_driver_session_id(value unit)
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
cabol_family_driver_waitid_nohang(value pid_value)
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
cabol_family_driver_group_other_count(value group_value, value excluded_value)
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
cabol_family_driver_open_directory_nofollow(value path_value)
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

CAMLprim value
cabol_family_driver_open_regular_at_nofollow(value directory_value,
    value leaf_value)
{
  CAMLparam2(directory_value, leaf_value);
  const char *leaf = String_val(leaf_value);
  size_t length = (size_t)caml_string_length(leaf_value);
  int descriptor;
  if (memchr(leaf, '\0', length) != NULL) {
    caml_invalid_argument("Driver_d2 snapshot leaf contains NUL");
  }
  if (length == 0U || memchr(leaf, '/', length) != NULL
      || (length == 1U && leaf[0] == '.')
      || (length == 2U && leaf[0] == '.' && leaf[1] == '.')) {
    caml_invalid_argument("Driver_d2 snapshot leaf is not canonical");
  }
  descriptor = openat(Int_val(directory_value), leaf,
      O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK | O_NOCTTY);
  if (descriptor < 0) {
    caml_uerror("openat", leaf_value);
  }
  CAMLreturn(Val_int(descriptor));
}

CAMLprim value
cabol_family_driver_unlinkat(value directory_value, value leaf_value,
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
cabol_family_driver_entry_matches_descriptor(value parent_value,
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
