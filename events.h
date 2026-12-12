#ifndef __PLATFORM_EVENTS_H__
#define __PLATFORM_EVENTS_H__
#include <stdint.h>

#define kEventLeftButtonDown 0xfac0b5e7
#define kEventRightButtonDown 0x1057ac50
#define kEventOtherButtonDown 0x9822ca20
#define kEventLeftButtonUp 0xf73e019e
#define kEventRightButtonUp 0x9160ff69
#define kEventOtherButtonUp 0x567302d9
#define kEventLeftButtonDragged 0x088e1f1b
#define kEventRightButtonDragged 0x29d4da42
#define kEventOtherButtonDragged 0x0ae3dd32
#define kEventLeftDoubleClick 0x5a92bc67
#define kEventRightDoubleClick 0xeeebbe60
#define kEventOtherDoubleClick 0xf6c60630
#define kEventMouseMoved 0x65db8b6f
#define kEventScrollWheel 0x626f90e3
#define kEventDragDrop 0x25989e7a
#define kEventDragEnter 0xc0e97a77
#define kEventKeyDown 0x83b19b78
#define kEventKeyUp 0xfca37d71
#define kEventModifiersChanged 0x416d6f64
#define kEventChar 0x2879e23d
#define kEventWindowPaint 0x7ef9e53b
#define kEventWindowClosed 0x7268e69d
#define kEventWindowResized 0xa216e847
#define kEventWindowChangedScreen 0x5fe6b4bf
#define kEventKillFocus 0xa7c0f8d7
#define kEventSetFocus 0xc399d265
#define kEventJoyAxisMotion 0x93e5a71b
#define kEventJoyButtonDown 0x6d4f8e2a
#define kEventJoyButtonUp 0x8b1c5f3d
#define kEventTimer 0xa8f3b521
#define kEventGesture 0xa8f3b522
#define kEventPointerCancel 0xa8f3b523
#define kEventAppearanceChanged 0xa8f3b524 // wParam: 1 when the OS now uses a dark appearance
#define kEventMenuCommand 0xa8f3b525 // wParam: the command of the chosen axSetApplicationMenu item
#define kEventOpenFile 0xa8f3b526 // lParam: local file path valid until message disposal

enum { AX_GESTURE_BEGIN, AX_GESTURE_UPDATE, AX_GESTURE_END, AX_GESTURE_CANCEL };
typedef struct {
  uint32_t phase;
  float x, y, previous_x, previous_y;
  float scale, rotation; // Incremental scale factor and clockwise radians.
  uint32_t time; // Direct-touch sample time in milliseconds. Zero for mouse and programmatic pans.
} ax_gesture_t;

enum {
  AX_POINTER_STYLUS = 1u << 0, AX_POINTER_TOUCH = 1u << 1,
  /* Direct-touch scroll lifecycle carried by kEventScrollWheel. */
  AX_POINTER_SCROLL_BEGIN = 1u << 2, AX_POINTER_SCROLL_UPDATE = 1u << 3,
  AX_POINTER_SCROLL_END = 1u << 4, AX_POINTER_SCROLL_CANCEL = 1u << 5
};
typedef struct {
  uint32_t flags;   /**< Device flags plus optional AX_POINTER_SCROLL_* lifecycle for direct-touch scrolling. */
  float altitude;   /**< Radians: 0 = parallel to the surface, π/2 = perpendicular. */
  uint32_t time;    /**< Sample time in milliseconds for touch samples; 0 when unknown. */
} ax_pointer_t;

#endif
