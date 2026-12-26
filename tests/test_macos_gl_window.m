#import <AppKit/AppKit.h>
#import <OpenGL/gl3.h>
#include <stdio.h>
#include "platform.h"

static GLuint compileShader(GLenum type, const GLchar *source)
{
  GLuint shader = glCreateShader(type);
  if (!shader) return 0;

  glShaderSource(shader, 1, &source, NULL);
  glCompileShader(shader);

  GLint compiled = GL_FALSE;
  glGetShaderiv(shader, GL_COMPILE_STATUS, &compiled);
  if (!compiled) {
    GLchar log[2048] = {0};
    glGetShaderInfoLog(shader, sizeof(log), NULL, log);
    fprintf(stderr, "GLSL 150 shader compile failed: %s\n", log);
    glDeleteShader(shader);
    return 0;
  }
  return shader;
}

static BOOL linkShaders(void)
{
  GLuint vertex = compileShader(GL_VERTEX_SHADER,
    "#version 150\n"
    "in vec4 position; out vec4 color;\n"
    "void main() { gl_Position = position; color = vec4(1.0); }\n");
  GLuint fragment = compileShader(GL_FRAGMENT_SHADER,
    "#version 150\n"
    "in vec4 color; out vec4 result;\n"
    "void main() { result = color; }\n");

  GLint linked = GL_FALSE;
  if (vertex && fragment) {
    GLuint program = glCreateProgram();
    if (program) {
      glAttachShader(program, vertex);
      glAttachShader(program, fragment);
      glLinkProgram(program);
      glGetProgramiv(program, GL_LINK_STATUS, &linked);
      if (!linked) {
        GLchar log[2048] = {0};
        glGetProgramInfoLog(program, sizeof(log), NULL, log);
        fprintf(stderr, "GLSL 150 program link failed: %s\n", log);
      }
      glDeleteProgram(program);
    }
  }
  if (vertex) glDeleteShader(vertex);
  if (fragment) glDeleteShader(fragment);
  return linked == GL_TRUE;
}

int main(void)
{
  @autoreleasepool {
    axInit();
    if (!axCreateWindow("GLSL 150 window test", 320, 256,
                        AX_WINDOW_HIDDEN | AX_WINDOW_DOUBLEBUFFER)) {
      fprintf(stderr, "Failed to create a platform OpenGL window\n");
      return 1;
    }

    NSOpenGLContext *context = [NSOpenGLContext currentContext];
    if (!context) {
      fprintf(stderr, "The platform window did not make its context current\n");
      axShutdown();
      return 1;
    }

    CGLContextObj cgl = [context CGLContextObj];
    CGLPixelFormatObj format = CGLGetPixelFormat(cgl);
    GLint screen = [context currentVirtualScreen];
    GLint accelerated = 0, doubleBuffer = 0, depth = 0, stencil = 0;
    CGLDescribePixelFormat(format, screen, kCGLPFAAccelerated, &accelerated);
    CGLDescribePixelFormat(format, screen, kCGLPFADoubleBuffer, &doubleBuffer);
    CGLDescribePixelFormat(format, screen, kCGLPFADepthSize, &depth);
    CGLDescribePixelFormat(format, screen, kCGLPFAStencilSize, &stencil);
    printf("Renderer: %s (accelerated: %s)\n",
           (const char *)glGetString(GL_RENDERER), accelerated ? "yes" : "no");
    printf("Window pixel format: double buffer=%d, depth=%d, stencil=%d\n",
           doubleBuffer, depth, stencil);

    BOOL linked = linkShaders();
    axShutdown();
    return linked && doubleBuffer && depth >= 24 && stencil >= 8 ? 0 : 1;
  }
}
