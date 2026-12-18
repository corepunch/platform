OUTDIR ?= .
LIBNAME = libplatform.$(LIB_EXT)
TARGET = $(OUTDIR)/$(LIBNAME)
HASH := \#
ARCH ?= $(shell uname -m)

# Platform detection
ifneq (,$(filter iphoneos iphonesimulator appletvos appletvsimulator,$(SDK)))
PLATFORM_OS := ios
PLATFORM_UNAME_S := iOS
else ifeq ($(SDK),android)
PLATFORM_OS := android
PLATFORM_UNAME_S := Android
else ifdef EMSCRIPTEN
PLATFORM_OS := emscripten
PLATFORM_UNAME_S := Emscripten
else ifeq ($(OS),Windows_NT)
PLATFORM_OS := windows
PLATFORM_UNAME_S := Windows_NT
else
PLATFORM_UNAME_S := $(shell uname -s)
ifeq ($(PLATFORM_UNAME_S),Darwin)
PLATFORM_OS := darwin
else ifeq ($(PLATFORM_UNAME_S),Linux)
PLATFORM_OS := linux
else ifneq (,$(findstring MINGW,$(PLATFORM_UNAME_S))$(findstring MSYS,$(PLATFORM_UNAME_S)))
PLATFORM_OS := windows
else
$(error Unsupported platform: $(PLATFORM_UNAME_S))
endif
endif

UNAME_S := $(PLATFORM_UNAME_S)

TEST_SRC = /tmp/test_platform_api.c
TEST_BIN = /tmp/test_platform_api
TEST_MSG_BIN  = /tmp/test_messages
TEST_TIMER_BIN = /tmp/test_timer
TEST_NET_BIN   = /tmp/test_net
TEST_FS_BIN    = /tmp/test_filesystem
TEST_AUDIO_BIN = /tmp/test_audio
TEST_MACOS_EVENTS_BIN = /tmp/test_macos_events
TEST_IOS_MESSAGE_QUEUE_BIN = /tmp/test_ios_message_queue

ifdef EMSCRIPTEN
	CC = emcc
	CFLAGS = -Wall -Wextra -fPIC -I.
	LDFLAGS = -sSIDE_MODULE=1 -sUSE_WEBGL2=1 -sMIN_WEBGL_VERSION=1 -sMAX_WEBGL_VERSION=2
	LIB_EXT = wasm
	FIND_SOURCES = ( find webgl -name "*.c"; find audio -name "*.c"; )
	LANG = c
else ifeq ($(PLATFORM_OS),ios)
	IOS_MIN ?= 16.0
	CC = xcrun --sdk $(SDK) clang
	SDK_PATH := $(shell xcrun --sdk $(SDK) --show-sdk-path)
	MIN_iphoneos := -miphoneos-version-min
	MIN_iphonesimulator := -mios-simulator-version-min
	MIN_appletvos := -mtvos-version-min
	MIN_appletvsimulator := -mtvos-simulator-version-min
	MIN_FLAG = $(MIN_$(SDK))=$(IOS_MIN)
	CFLAGS = -Wall -Wextra -I. -arch $(ARCH) -isysroot "$(SDK_PATH)" $(MIN_FLAG) -fobjc-arc -Wno-deprecated-declarations
	LIB_EXT = a
	FIND_SOURCES = ( find ios -name '*.m'; find unix -name '*.c'; find audio -name '*.c'; )
	LANG = objective-c
	HAS_WINDOWING := 1
else ifeq ($(PLATFORM_OS),android)
	# make SDK=android ANDROID_NDK=/path/to/ndk [ARCH=aarch64|x86_64] [ANDROID_API=26]
	ANDROID_API ?= 26
	ANDROID_HOST := $(firstword $(wildcard $(ANDROID_NDK)/toolchains/llvm/prebuilt/*))
	CC = $(ANDROID_HOST)/bin/clang --target=$(ARCH)-linux-android$(ANDROID_API)
	AR = $(ANDROID_HOST)/bin/llvm-ar
	CFLAGS = -Wall -Wextra -fPIC -I. -I$(ANDROID_NDK)/sources/android/native_app_glue
	LIB_EXT = a
	FIND_SOURCES = ( find android -name "*.c"; find unix -name "*.c"; find audio -name "*.c"; )
	LANG = c
	HAS_WINDOWING := 1
else ifeq ($(PLATFORM_OS),darwin)
	CC = clang
	CFLAGS = -Wall -Wextra -fPIC -I. -DGL_SILENCE_DEPRECATION -Wno-deprecated-declarations
	LDFLAGS = -dynamiclib -framework AppKit -framework Cocoa -framework OpenGL -framework IOSurface -framework Security -framework CoreFoundation -framework AudioToolbox -install_name @rpath/$(LIBNAME)
	LIB_EXT = dylib
	FIND_SOURCES = ( find macos -name "*.m"; find unix -name "*.c"; find audio -name "*.c"; )
	LANG = objective-c
	TEST_LDFLAGS = -L$(abspath $(OUTDIR)) -lplatform -rpath $(abspath $(OUTDIR))
	HAS_WINDOWING := 1
else ifeq ($(PLATFORM_OS),linux)
	CC = gcc
	CFLAGS = -Wall -Wextra -fPIC -I.
	LDFLAGS = -shared -ldl
	LIB_EXT = so
	# Try to detect Wayland libraries
	WAYLAND_LIBS := $(shell pkg-config --libs wayland-client wayland-egl xkbcommon egl gl 2>/dev/null)
	ifneq ($(WAYLAND_LIBS),)
		CFLAGS += $(shell pkg-config --cflags wayland-client wayland-egl xkbcommon egl gl 2>/dev/null)
		LDFLAGS += $(WAYLAND_LIBS)
		FIND_SOURCES = ( find wayland -name "*.c"; find unix -name "*.c"; find audio -name "*.c"; )
		HAS_WINDOWING := 1
	else
		# Try to detect X11 libraries as fallback
		X11_LIBS := $(shell pkg-config --libs x11 egl gl 2>/dev/null)
		ifneq ($(X11_LIBS),)
			CFLAGS += $(shell pkg-config --cflags x11 egl gl 2>/dev/null)
			LDFLAGS += $(X11_LIBS)
			FIND_SOURCES = ( find x11 -name "*.c"; find unix -name "*.c"; find audio -name "*.c"; )
			HAS_WINDOWING := 1
		else
			# Fallback to unix-only (no windowing support)
			FIND_SOURCES = ( find unix -name "*.c"; find audio -name "*.c"; )
			HAS_WINDOWING := 0
		endif
	endif
	# Optional ALSA playback. Without it, WAV load/mix still build and the device open fails.
	ALSA_LIBS := $(shell pkg-config --libs alsa 2>/dev/null)
	ifneq ($(ALSA_LIBS),)
		CFLAGS += $(shell pkg-config --cflags alsa 2>/dev/null) -DHAVE_ALSA
		LDFLAGS += $(ALSA_LIBS)
	endif
	# Optional OpenSSL support for TLS on Linux
	OPENSSL_LIBS := $(shell pkg-config --libs openssl 2>/dev/null)
	ifneq ($(OPENSSL_LIBS),)
		CFLAGS  += $(shell pkg-config --cflags openssl 2>/dev/null) -DHAVE_OPENSSL
		LDFLAGS += $(OPENSSL_LIBS)
	endif
	LANG = c
	TEST_LDFLAGS = -L$(abspath $(OUTDIR)) -lplatform -Wl,-rpath,$(abspath $(OUTDIR)) -Wl,--allow-shlib-undefined
else ifeq ($(PLATFORM_OS),windows)
	CC = gcc
	CFLAGS = -Wall -Wextra -I. -DPLATFORM_BUILD
	LDFLAGS = -shared \
	          -Wl,--out-implib,$(OUTDIR)/libplatform.dll.a \
	          -lopengl32 -lgdi32 -luser32 -lcomdlg32 \
	          -lole32 -lshell32 -ladvapi32 -lws2_32 -lxinput1_4 -lsecur32 -lwinmm
	LIB_EXT = dll
	FIND_SOURCES = ( find windows -name "*.c"; find audio -name "*.c"; )
	LANG = c
	# Put the test binary next to the DLL so Windows finds it at runtime
	TEST_SRC = $(OUTDIR)/test_platform_api_tmp.c
	TEST_BIN = $(OUTDIR)/test_platform_api.exe
	TEST_LDFLAGS = -L$(abspath $(OUTDIR)) -lplatform -lws2_32
	TEST_MSG_BIN   = $(OUTDIR)/test_messages.exe
	TEST_TIMER_BIN = $(OUTDIR)/test_timer.exe
	TEST_NET_BIN   = $(OUTDIR)/test_net.exe
	TEST_FS_BIN    = $(OUTDIR)/test_filesystem.exe
	TEST_AUDIO_BIN = $(OUTDIR)/test_audio.exe
	HAS_WINDOWING := 1
else
	$(error Unsupported OS: $(PLATFORM_UNAME_S))
endif

all: $(TARGET)

ifeq ($(HAS_WINDOWING),1)
CFLAGS += -DHAVE_WINDOWING
endif

ifeq ($(PLATFORM_OS),darwin)
CFLAGS += -arch $(ARCH)
LDFLAGS += -arch $(ARCH)
endif

# METAL=1: Apple windows are backed by a CAMetalLayer and create no OpenGL
# context; the renderer presents frames itself (see axGetMetalLayer).
ifeq ($(METAL),1)
ifneq (,$(filter darwin ios,$(PLATFORM_OS)))
CFLAGS += -DAX_METAL=1
LDFLAGS += -framework Metal -framework QuartzCore
endif
endif

ifeq ($(PLATFORM_OS),ios)
IOS_SOURCES := $(wildcard ios/*.m unix/*.c audio/*.c audio/*.h ios/*.h) platform.h events.h rc_server_impl.c
.PHONY: ios-settings
ios-settings:
	@mkdir -p "$(OUTDIR)"
	@printf '%s\n' '$(CC) $(CFLAGS)' > "$(OUTDIR)/ios-settings.tmp"
	@cmp -s "$(OUTDIR)/ios-settings.tmp" "$(OUTDIR)/ios-settings" || cp "$(OUTDIR)/ios-settings.tmp" "$(OUTDIR)/ios-settings"
$(OUTDIR)/ios-settings: ios-settings
$(TARGET): $(IOS_SOURCES) $(OUTDIR)/ios-settings
	$(FIND_SOURCES) | sed 's|.*|$(HASH)include "&"|' | $(CC) $(CFLAGS) -DHAVE_WINDOWING -x $(LANG) -c - -o "$(OUTDIR)/platform.o"
	xcrun --sdk $(SDK) ar rcs "$@" "$(OUTDIR)/platform.o"
else ifeq ($(PLATFORM_OS),android)
ANDROID_SOURCES := $(wildcard android/*.c android/*.h unix/*.c audio/*.c) platform.h events.h rc_server_impl.c
$(TARGET): $(ANDROID_SOURCES)
	@mkdir -p "$(OUTDIR)"
	$(FIND_SOURCES) | sed 's|.*|$(HASH)include "&"|' | $(CC) $(CFLAGS) -DHAVE_WINDOWING -x $(LANG) -c - -o "$(OUTDIR)/platform.o"
	$(AR) rcs "$@" "$(OUTDIR)/platform.o"
else
PLATFORM_SOURCES := $(shell $(FIND_SOURCES))
$(TARGET): $(PLATFORM_SOURCES) platform.h events.h rc_server_impl.c
	$(FIND_SOURCES) | sed 's|.*|$(HASH)include "&"|' | $(CC) $(CFLAGS) -x $(LANG) - $(LDFLAGS) -o $@

endif

# Parse platform.h to find all AX_API functions, generate a C test that asserts
# each function pointer is non-NULL (i.e. the symbol is defined), then compile,
# link and run that test against the built library.
.PHONY: test test-api
ifdef EMSCRIPTEN
test test-api:
	@echo "API test skipped for WebGL/Emscripten (WASM side modules cannot be linked natively)"
else
test: test-api
test-api: $(TARGET)
	@$(CC) $(CFLAGS) -DAX_API=AX_API -E -P -x c platform.h > $(TEST_SRC).api
	@printf '#include "platform.h"\n#include <assert.h>\nint main(void) {\n' > $(TEST_SRC)
	@awk '/^AX_API[[:space:]]/ { line=$$0; while (line !~ /;/ && (getline nl) > 0) line=line " " nl; sub(/^AX_API[[:space:]]+/, "", line); n=split(line, parts, "("); if (n < 2) next; m=split(parts[1], toks, /[^A-Za-z0-9_]+/); name=toks[m]; if (name != "") printf "    assert(%s != NULL);\n", name }' $(TEST_SRC).api >> $(TEST_SRC)
	@printf '    return 0;\n}\n' >> $(TEST_SRC)
	@$(CC) -I. $(filter -DAX_METAL%,$(CFLAGS)) $(TEST_SRC) $(TEST_LDFLAGS) -o $(TEST_BIN)
	@$(TEST_BIN)
	@rm -f $(TEST_SRC) $(TEST_SRC).api $(TEST_BIN)
	@echo "All platform API functions are defined."
test:
ifeq ($(HAS_WINDOWING),1)
	@$(CC) -I. tests/test_messages.c $(TEST_LDFLAGS) -o $(TEST_MSG_BIN)
	@$(TEST_MSG_BIN)
	@rm -f $(TEST_MSG_BIN)
	@echo "Message queue tests passed."
	@$(CC) -I. tests/test_timer.c $(TEST_LDFLAGS) -o $(TEST_TIMER_BIN)
	@$(TEST_TIMER_BIN)
	@rm -f $(TEST_TIMER_BIN)
	@echo "Timer tests passed."
else
	@echo "Message queue and timer tests skipped (no windowing backend)."
endif
	@$(CC) -I. tests/test_net.c $(TEST_LDFLAGS) -o $(TEST_NET_BIN)
	@$(TEST_NET_BIN)
	@rm -f $(TEST_NET_BIN)
	@echo "Network tests passed."
	@$(CC) -I. tests/test_filesystem.c $(TEST_LDFLAGS) -o $(TEST_FS_BIN)
	@$(TEST_FS_BIN)
	@rm -f $(TEST_FS_BIN)
	@echo "Filesystem tests passed."
	@$(CC) -I. tests/test_audio.c $(TEST_LDFLAGS) -o $(TEST_AUDIO_BIN)
	@$(TEST_AUDIO_BIN)
	@rm -f $(TEST_AUDIO_BIN)
	@echo "Audio tests passed."
endif

clean:
	rm -f $(TARGET)

ifeq ($(PLATFORM_OS),darwin)
test: test-ios-message-queue
test-ios-message-queue:
	@$(CC) -Wall -Wextra -Werror -I. -DIOS_MESSAGE_QUEUE_TESTING tests/test_ios_message_queue.c ios/ios_message_queue.m -framework CoreFoundation -o $(TEST_IOS_MESSAGE_QUEUE_BIN)
	@$(TEST_IOS_MESSAGE_QUEUE_BIN)
	@rm -f $(TEST_IOS_MESSAGE_QUEUE_BIN)

test: test-macos-events
test-macos-events: $(TARGET)
	@$(CC) -I. tests/test_macos_events.m $(TEST_LDFLAGS) -framework AppKit -o $(TEST_MACOS_EVENTS_BIN)
	@NSZombieEnabled=YES $(TEST_MACOS_EVENTS_BIN)

test: test-macos-file-dialog
test-macos-file-dialog:
	@$(CC) -I. -Wno-deprecated-declarations tests/test_macos_file_dialog.m -framework AppKit -framework Security -o /tmp/test_macos_file_dialog
	@/tmp/test_macos_file_dialog 0
	@NSZombieEnabled=YES /tmp/test_macos_file_dialog
endif

install: $(TARGET)
	install -d /usr/local/lib /usr/local/include
	install -m 755 $(TARGET) /usr/local/lib/
	install -m 644 platform.h /usr/local/include/

.PHONY: all clean install test test-macos-events test-macos-file-dialog test-ios-message-queue
