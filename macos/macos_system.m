#import <AppKit/AppKit.h>
#import <Foundation/Foundation.h>

#include <mach-o/dyld.h>

#include "macos_local.h"

#include <TargetConditionals.h>

extern bool_t g_refreshAssets;
NSString *appName = @"CorePunch";

static char documents[1024] = { 0 };
static char local[1024] = { 0 };
static char share[1024] = { 0 };

//void Menu_Command(uint32_t eventType);
//void INP_NullEvent(void);

bool_t __openFile = FALSE;
char const *__openFileType = NULL;
void (*__openProjectFile)(char const *);

void axOpenFile(char const *ext, void (*callback)(char const *)) {
	__openFile = TRUE;
	__openFileType = ext;
	__openProjectFile = callback;
}

void axOpenFolder(void (*callback)(char const *)) {
	__openFile = TRUE;
	__openFileType = NULL;
	__openProjectFile = callback;
}

char const *axDocumentsDirectory(void) {
    if (documents[0] == 0) {
        NSFileManager *fileManager = [NSFileManager defaultManager];
        NSArray<NSURL*>* urls = [fileManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask];
        NSString *path = [urls[0] path];
        memcpy(documents, [path UTF8String], MIN([path length] + 1, sizeof(documents)));
    }
	return documents;
}

char const *axSettingsDirectory(void) {
    if (local[0] == 0) {
        NSFileManager *fileManager = [NSFileManager defaultManager];
        NSArray<NSURL*>* urls = [fileManager URLsForDirectory:NSApplicationSupportDirectory inDomains:NSUserDomainMask];
        NSString *applicationSupportDirectory = [urls[0] path];
        NSString *path = [applicationSupportDirectory stringByAppendingPathComponent:appName];
        NSError *errorw;
        
        [fileManager createDirectoryAtPath:path
               withIntermediateDirectories:YES
                                attributes:nil
                                     error:&errorw];

        memcpy(local, [path UTF8String], MIN([path length] + 1, sizeof(local)));
    }
	return local;
}


char const *axShareDirectory(void) {
    if (share[0] == 0) {
        unsigned size = sizeof(share);
        _NSGetExecutablePath(share, &size);
        char *c = share + strlen(share) - 1;
#if !TARGET_OS_IPHONE && !TARGET_IPHONE_SIMULATOR
        char const *resource = "/Resources/";
        for (int i = 1;; c--) {
            if (*c == '/') {
                if (i > 0){
                    i--;
                } else {
                    break;
                }
            }
        }
        strcpy(c, resource);
#else
        for (; *c != '/'; c--);
        *(c + 1) = 0;
#endif
    }
    return share;
}

char const *axLibDirectory(void) {
    return axShareDirectory();
}

void axSetDragContents(char const *contents) {
  (void)contents;
}

char const *axGetPlatform(void) {
    return "macos";
}

char const *axGetPreferredLanguages(void) {
  static char tags[512];
  NSString *joined = [NSLocale.preferredLanguages componentsJoinedByString:@","];
  snprintf(tags, sizeof tags, "%s", joined.UTF8String ? joined.UTF8String : "");
  return tags;
}

bool_t axIsDarkTheme(void) {
  NSAppearance *appearance = [NSApp effectiveAppearance];
  NSAppearanceName bestMatch = [appearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameDarkAqua, NSAppearanceNameAqua]];
  return [bestMatch isEqualToString:NSAppearanceNameDarkAqua] ? TRUE : FALSE;
}

#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/wait.h>

int axExecuteProcess(char const *process) {
  (void)process;
#if 0
    pid_t pid;
    
    // Fork the process
    pid = fork();
    if (pid < 0) {
        // Fork failed
        perror("fork");
        return 1;
    }
    
    if (pid == 0) { // Child process
                    // Define the command and arguments
        char *command = "./orca";
        char *args[] = {
            "./orca",
            "-data=/Users/igor/Developer/ui-framework/projects/cluster/Cluster.xml",
            "-start=Cluster/Screens/InstrumentCluster",
            NULL // NULL-terminate the argument list
        };
        
        // Execute the command
        execvp(command, args);
        
        // If execvp fails
        perror("execvp");
        exit(1);
    } else { // Parent process
             // Do not wait for the child process
        fprintf(stderr, "Child process (PID %d) started in parallel\n", pid);
        
        // Optionally, you can perform other tasks here in the parent process
        
        // Return 0 to indicate success
        return 0;
    }
#endif
	return 0;
}

void axSetCursor(int cursor_id) {
  NSCursor *cursor;
  switch (cursor_id) {
    case curIBeam:      cursor = [NSCursor IBeamCursor]; break;
    case curResizeH:    cursor = [NSCursor resizeLeftRightCursor]; break;
    case curResizeV:    cursor = [NSCursor resizeUpDownCursor]; break;
    case curResizeNESW: cursor = [NSCursor closedHandCursor]; break;
    case curResizeNWSE: cursor = [NSCursor closedHandCursor]; break;
    case curCrosshair:  cursor = [NSCursor crosshairCursor]; break;
    case curWait:       cursor = [NSCursor operationNotAllowedCursor]; break;
    case curNotAllowed: cursor = [NSCursor operationNotAllowedCursor]; break;
    default:            cursor = [NSCursor arrowCursor]; break;
  }
  [cursor set];
}

void axInit(void) {
  //    id menubar     = [[NSMenu new] autorelease];
  //    id appMenuItem = [[NSMenuItem new] autorelease];
  //    [menubar addItem:appMenuItem];
  //
  //    id appMenu      = [[NSMenu new] autorelease];
  //    id appName      = [[NSProcessInfo processInfo] processName];
  //    id quitTitle    = [@"Quit " stringByAppendingString:appName];
  //    id quitMenuItem = [[[NSMenuItem alloc] initWithTitle:quitTitle
  //                                                  action:@selector(terminate:)
  //                                           keyEquivalent:@"q"] autorelease];
  //    [appMenu addItem:quitMenuItem];
  //    [appMenuItem setSubmenu:appMenu];
  
  [NSApplication sharedApplication];
  [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
  [NSApp finishLaunching];
  //    [NSApp setMainMenu:menubar];
  
  NSAppearance *appearance = [NSApp effectiveAppearance];
  NSAppearanceName bestMatch = [appearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameDarkAqua, NSAppearanceNameAqua]];
  
  if ([bestMatch isEqualToString:NSAppearanceNameDarkAqua]) {
    NSLog(@"App started in Dark Mode");
  } else {
    NSLog(@"App started in Light Mode");
  }
}

