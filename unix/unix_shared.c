#include <sys/stat.h>
#include <sys/time.h>
#include <time.h>
#include <dirent.h>
#include <unistd.h>
#include <errno.h>
#include <dlfcn.h>
#include <stdio.h>

#include "../platform.h"

#ifndef __APPLE__
#include <stdlib.h>
#include <string.h>

/* POSIX locale names ("pt_BR.UTF-8@euro") become BCP 47 tags ("pt-BR"). */
static size_t
unix_language_tag(char const *name, size_t length, char *out, size_t size)
{
  size_t n = 0;
  for (size_t i = 0; i < length && name[i] != '.' && name[i] != '@' && n + 1 < size; i++)
    out[n++] = name[i] == '_' ? '-' : name[i];
  out[n] = 0;
  return (!strcmp(out, "C") || !strcmp(out, "POSIX")) ? 0 : n;
}

char const *
axGetPreferredLanguages(void)
{
  /* LANGUAGE is a colon-separated priority list; it applies only when a
   * locale is set, as in GNU gettext. Otherwise the first locale variable. */
  static char tags[512];
  char const *locale = NULL;
  char const *names[] = {"LC_ALL", "LC_MESSAGES", "LANG"};
  for (size_t i = 0; i < sizeof names / sizeof *names && !locale; i++) {
    char const *value = getenv(names[i]);
    if (value && *value) locale = value;
  }
  char const *list = getenv("LANGUAGE");
  if (!list || !*list || !locale || !strcmp(locale, "C") || !strcmp(locale, "POSIX")) list = locale;
  size_t used = 0;
  tags[0] = 0;
  for (char const *p = list; p && *p;) {
    size_t length = strcspn(p, ":");
    char tag[64];
    size_t n = unix_language_tag(p, length, tag, sizeof tag);
    if (n && used + n + 2 < sizeof tags) {
      if (used) tags[used++] = ',';
      memcpy(tags + used, tag, n + 1);
      used += n;
    }
    p += length;
    if (*p) p++;
  }
  return tags;
}
#endif

longTime_t
axGetMilliseconds(void)
{
  struct timeval tp;
  struct timezone tzp;
  static long secbase;

  gettimeofday(&tp, &tzp);

  if (!secbase) {
    secbase = tp.tv_sec;
    return tp.tv_usec / 1000;
  }

  return (tp.tv_sec - secbase) * 1000 + tp.tv_usec / 1000;
}

void
axSleep(longTime_t msec)
{
  struct timespec ts;

  ts.tv_sec = msec / 1000;
  ts.tv_nsec = (msec % 1000) * 1000000;

  nanosleep(&ts, &ts);
}

typedef struct
{
  char const *name;
  uint32_t keynum;
} keyname_t;

keyname_t keynames[] = { { "tab", AX_KEY_TAB },
  { "enter", AX_KEY_ENTER },
  { "escape", AX_KEY_ESCAPE },
  { "space", AX_KEY_SPACE },
  { "backspace", AX_KEY_BACKSPACE },
  { "up", AX_KEY_UPARROW },
  { "down", AX_KEY_DOWNARROW },
  { "left", AX_KEY_LEFTARROW },
  { "right", AX_KEY_RIGHTARROW },
  
  { "alt", AX_KEY_ALT },
  { "ctrl", AX_KEY_CTRL },
  { "shift", AX_KEY_SHIFT },
  
  { "f1", AX_KEY_F1 },
  { "f2", AX_KEY_F2 },
  { "f3", AX_KEY_F3 },
  { "f4", AX_KEY_F4 },
  { "f5", AX_KEY_F5 },
  { "f6", AX_KEY_F6 },
  { "f7", AX_KEY_F7 },
  { "f8", AX_KEY_F8 },
  { "f9", AX_KEY_F9 },
  { "f10", AX_KEY_F10 },
  { "f11", AX_KEY_F11 },
  { "f12", AX_KEY_F12 },
  
  { "ins", AX_KEY_INS },
  { "del", AX_KEY_DEL },
  { "pgdn", AX_KEY_PGDN },
  { "pgup", AX_KEY_PGUP },
  { "home", AX_KEY_HOME },
  { "end", AX_KEY_END },
  
  { "mouse1", AX_KEY_MOUSE1 },
  { "mouse2", AX_KEY_MOUSE2 },
  { "mouse3", AX_KEY_MOUSE3 },
  
  { "joy1", AX_KEY_JOY1 },
  { "joy2", AX_KEY_JOY2 },
  { "joy3", AX_KEY_JOY3 },
  { "joy4", AX_KEY_JOY4 },
  
  { "aux1", AX_KEY_AUX1 },
  { "aux2", AX_KEY_AUX2 },
  { "aux3", AX_KEY_AUX3 },
  { "aux4", AX_KEY_AUX4 },
  { "aux5", AX_KEY_AUX5 },
  { "aux6", AX_KEY_AUX6 },
  { "aux7", AX_KEY_AUX7 },
  { "aux8", AX_KEY_AUX8 },
  { "aux9", AX_KEY_AUX9 },
  { "aux10", AX_KEY_AUX10 },
  { "aux11", AX_KEY_AUX11 },
  { "aux12", AX_KEY_AUX12 },
  { "aux13", AX_KEY_AUX13 },
  { "aux14", AX_KEY_AUX14 },
  { "aux15", AX_KEY_AUX15 },
  { "aux16", AX_KEY_AUX16 },
  { "aux17", AX_KEY_AUX17 },
  { "aux18", AX_KEY_AUX18 },
  { "aux19", AX_KEY_AUX19 },
  { "aux20", AX_KEY_AUX20 },
  { "aux21", AX_KEY_AUX21 },
  { "aux22", AX_KEY_AUX22 },
  { "aux23", AX_KEY_AUX23 },
  { "aux24", AX_KEY_AUX24 },
  { "aux25", AX_KEY_AUX25 },
  { "aux26", AX_KEY_AUX26 },
  { "aux27", AX_KEY_AUX27 },
  { "aux28", AX_KEY_AUX28 },
  { "aux29", AX_KEY_AUX29 },
  { "aux30", AX_KEY_AUX30 },
  { "aux31", AX_KEY_AUX31 },
  { "aux32", AX_KEY_AUX32 },
  
  { "kp_home", AX_KEY_KP_HOME },
  { "kp_uparrow", AX_KEY_KP_UPARROW },
  { "kp_pgup", AX_KEY_KP_PGUP },
  { "kp_leftarrow", AX_KEY_KP_LEFTARROW },
  { "kp_5", AX_KEY_KP_5 },
  { "kp_rightarrow", AX_KEY_KP_RIGHTARROW },
  { "kp_end", AX_KEY_KP_END },
  { "kp_downarrow", AX_KEY_KP_DOWNARROW },
  { "kp_pgdn", AX_KEY_KP_PGDN },
  { "kp_enter", AX_KEY_KP_ENTER },
  { "kp_ins", AX_KEY_KP_INS },
  { "kp_del", AX_KEY_KP_DEL },
  { "kp_slash", AX_KEY_KP_SLASH },
  { "kp_minus", AX_KEY_KP_MINUS },
  { "kp_plus", AX_KEY_KP_PLUS },
  
  { "mwheelup", AX_KEY_MWHEELUP },
  { "mwheeldown", AX_KEY_MWHEELDOWN },
  
  { "pause", AX_KEY_PAUSE },
  
  { "semicolon",
    ';' }, // because a raw semicolon seperates commands
  
  { NULL, 0 } };

char keyshift[256];

char const *
axKeynumToString(uint32_t keynum)
{
  keyname_t* kn;
  static char tinystr[2];
  keynum = keynum&0xff;
  if (keynum == (uint32_t)-1)
    return "<KEY NOT FOUND>";
  if (keynum > 32 && keynum < 127) { // printable ascii
    tinystr[0] = keynum;
    tinystr[1] = 0;
    return tinystr;
  }
  for (kn = keynames; kn->name; kn++)
    if (keynum == kn->keynum)
      return kn->name;
  return "<UNKNOWN KEYNUM>";
}

void *
axDynlibOpen(char const *path)
{
  return dlopen(path, RTLD_LAZY);
}

void *
axDynlibSym(void *handle, char const *sym)
{
  return dlsym(handle, sym);
}

void
axDynlibClose(void *handle)
{
  if (handle)
    dlclose(handle);
}

char const *
axDynlibError(void)
{
  return dlerror();
}

bool_t
axMkDir(char const *path)
{
  if (mkdir(path, 0777) == 0)
    return TRUE;
  
  if (errno == EEXIST) {
    /* Verify it's actually a directory, not a file */
    struct stat st;
    if (stat(path, &st) == 0 && S_ISDIR(st.st_mode))
      return TRUE;
  }
  
  return FALSE;
}

bool_t
axListDir(char const *path, AXDirCallback cb, void *userdata)
{
  DIR *dir = opendir(path);
  if (!dir)
    return FALSE;

  struct dirent *ent;
  while ((ent = readdir(dir)) != NULL) {
    if (strcmp(ent->d_name, ".") == 0 || strcmp(ent->d_name, "..") == 0)
      continue;

    char full[1024];
    int n = snprintf(full, sizeof(full), "%s/%s", path, ent->d_name);
    if (n < 0 || (size_t)n >= sizeof(full))
      continue; /* path too long, skip entry */

    struct stat st;
    if (stat(full, &st) != 0)
      continue;

    AXdirent entry;
    memset(&entry, 0, sizeof(entry));
    strncpy(entry.name, ent->d_name, sizeof(entry.name) - 1);
    entry.is_directory = S_ISDIR(st.st_mode) ? TRUE : FALSE;
    entry.is_hidden    = (ent->d_name[0] == '.') ? TRUE : FALSE;
    entry.size         = entry.is_directory ? 0 : (size_t)st.st_size;
    entry.modified     = st.st_mtime;

    if (!cb(&entry, userdata))
      break;
  }

  closedir(dir);
  return TRUE;
}

bool_t
axPathExists(char const *path)
{
  struct stat st;
  return (path && stat(path, &st) == 0) ? TRUE : FALSE;
}

bool_t
axGetCwd(char *buf, size_t sz)
{
  return getcwd(buf, sz) != NULL ? TRUE : FALSE;
}

/* Headless fallback: compiled only when no windowing backend is present
 * (i.e. HAVE_WINDOWING is not defined).  Windowing backends (wayland, x11,
 * macOS, Windows) define axSettingsDirectory themselves; including both in
 * the same single-TU build would cause a redefinition error.
 *
 * Returns $HOME/.config, or /tmp if $HOME is unset.
 *
 * Note: initialisation races are benign here (worst case: the snprintf runs
 * twice and produces the same result) – matching the pattern used by the
 * windowing backends that share the same read-then-write pattern.
 */
char const *
axSettingsDirectory(void);
#ifndef HAVE_WINDOWING
#ifndef __APPLE__
char const *
axSettingsDirectory(void)
{
  static char dir[512] = {0};
  if (dir[0] == '\0') {
    char const *home = getenv("HOME");
    if (home && home[0])
      snprintf(dir, sizeof(dir), "%s/.config", home);
    else
      snprintf(dir, sizeof(dir), "/tmp");
    /* Best-effort: ignore return value; save/load will fail meaningfully if
     * the directory cannot be created. */
    (void)mkdir(dir, 0755);
  }
  return dir;
}
#endif
#endif /* !HAVE_WINDOWING */

static bool_t
axBuildSettingsPath(char *out, size_t out_sz, char const *name)
{
  if (!out || out_sz == 0 || !name || !name[0])
    return FALSE;

  char const *base = axSettingsDirectory();
  if (!base || !base[0])
    return FALSE;

  /* Best-effort: create the settings directory if it doesn't exist yet.
   * Windowing backends (x11, wayland) return the path but don't mkdir it,
   * unlike the headless fallback and the Windows backend (CreateDirectoryA). */
  (void)mkdir(base, 0755);

  int n = snprintf(out, out_sz, "%s/%s", base, name);
  return (n > 0 && (size_t)n < out_sz) ? TRUE : FALSE;
}

bool_t
axSettingsSave(char const *name, void const *data, size_t size)
{
  if (!data || size == 0)
    return FALSE;

  char path[1024];
  if (!axBuildSettingsPath(path, sizeof(path), name))
    return FALSE;

  FILE *fp = fopen(path, "wb");
  if (!fp)
    return FALSE;

  size_t wrote = fwrite(data, 1, size, fp);
  fclose(fp);
  return (wrote == size) ? TRUE : FALSE;
}

bool_t
axSettingsLoad(char const *name, void *data, size_t capacity, size_t *out_size)
{
  if (out_size)
    *out_size = 0;
  if (!data || capacity == 0)
    return FALSE;

  char path[1024];
  if (!axBuildSettingsPath(path, sizeof(path), name))
    return FALSE;

  FILE *fp = fopen(path, "rb");
  if (!fp)
    return FALSE;

  if (fseek(fp, 0, SEEK_END) != 0) {
    fclose(fp);
    return FALSE;
  }

  long sz = ftell(fp);
  if (sz < 0 || (size_t)sz > capacity) {
    fclose(fp);
    return FALSE;
  }

  if (fseek(fp, 0, SEEK_SET) != 0) {
    fclose(fp);
    return FALSE;
  }

  size_t need = (size_t)sz;
  size_t got = fread(data, 1, need, fp);
  fclose(fp);
  if (got != need)
    return FALSE;

  if (out_size)
    *out_size = got;
  return TRUE;
}
