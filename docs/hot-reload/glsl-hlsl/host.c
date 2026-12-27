/*
 * The application: it holds a counter and a buffer, and relinks its one program object with
 * the compute shader of another version while it runs. OpenGL on Mesa without a window.
 */
#include <EGL/egl.h>
#include <EGL/eglext.h>
#define GL_GLEXT_PROTOTYPES
#include <GL/glcorearb.h>
#include <stdio.h>
#include <stdlib.h>

struct out { int word; int bias; float price; };

static GLuint program, attached, item, result;
static int count;

static void fail(const char *what) { fprintf(stderr, "%s\n", what); exit(1); }
static void say(const char *key, const char *answer, const char *saw) { printf("%s\t%s\t%s\n", key, answer, saw); }

/* Relinks the program object with the shader of a version. 0: compile or link failed. */
static int reload(const char *version, char *log, int size)
{
    char path[64], source[4096];
    const char *src = source;
    GLint ok;
    snprintf(path, sizeof path, "%s/shop.comp", version);
    FILE *f = fopen(path, "r");
    if (!f) fail(path);
    source[fread(source, 1, sizeof source - 1, f)] = 0;
    fclose(f);
    GLuint shader = glCreateShader(GL_COMPUTE_SHADER);
    glShaderSource(shader, 1, &src, NULL);
    glCompileShader(shader);
    glGetShaderiv(shader, GL_COMPILE_STATUS, &ok);
    if (!ok) { if (log) glGetShaderInfoLog(shader, size, NULL, log); glDeleteShader(shader); return 0; }
    if (attached) glDetachShader(program, attached);
    glAttachShader(program, shader);
    glLinkProgram(program);
    attached = shader;
    glGetProgramiv(program, GL_LINK_STATUS, &ok);
    if (!ok) { if (log) glGetProgramInfoLog(program, size, NULL, log); return 0; }
    return 1;
}

/* One frame: the application counts and the shader runs. */
static struct out frame(void)
{
    struct out o = {0, 0, 0};
    count++;
    glBindBuffer(GL_SHADER_STORAGE_BUFFER, result);
    glBufferSubData(GL_SHADER_STORAGE_BUFFER, 0, sizeof o, &o);
    glDispatchCompute(1, 1, 1);
    glMemoryBarrier(GL_BUFFER_UPDATE_BARRIER_BIT);
    glFinish();
    glBindBuffer(GL_SHADER_STORAGE_BUFFER, result);
    glGetBufferSubData(GL_SHADER_STORAGE_BUFFER, 0, sizeof o, &o);
    return o;
}

/* The offset of a member of the buffer block "Item" in the linked program. */
static int offset_of(const char *member)
{
    GLuint index = glGetProgramResourceIndex(program, GL_BUFFER_VARIABLE, member);
    GLenum prop = GL_OFFSET;
    GLint offset = -1;
    if (index == GL_INVALID_INDEX) fail(member);
    glGetProgramResourceiv(program, GL_BUFFER_VARIABLE, index, 1, &prop, 1, NULL, &offset);
    return offset;
}

static void swap(const char *version, int word)
{
    char log[512];
    if (!getenv("NOSWAP") && !reload(version, log, sizeof log)) fail(log);
    if (frame().word != word) { fprintf(stderr, "the new code did not arrive: %s\n", version); exit(1); }
}

int main(void)
{
    char saw[600], log[512];
    PFNEGLGETPLATFORMDISPLAYEXTPROC display_of =
        (PFNEGLGETPLATFORMDISPLAYEXTPROC)eglGetProcAddress("eglGetPlatformDisplayEXT");
    EGLDisplay display = display_of(EGL_PLATFORM_SURFACELESS_MESA, EGL_DEFAULT_DISPLAY, NULL);
    if (!eglInitialize(display, NULL, NULL) || !eglBindAPI(EGL_OPENGL_API)) fail("no EGL");
    EGLint attrs[] = {EGL_CONTEXT_MAJOR_VERSION, 4, EGL_CONTEXT_MINOR_VERSION, 5, EGL_NONE};
    EGLContext context = eglCreateContext(display, EGL_NO_CONFIG_KHR, EGL_NO_CONTEXT, attrs);
    if (!eglMakeCurrent(display, EGL_NO_SURFACE, EGL_NO_SURFACE, context)) fail("no context");
    printf("glsl: OpenGL %s, %s\n", glGetString(GL_VERSION), glGetString(GL_RENDERER));

    int price = 5;
    glGenBuffers(1, &item);
    glBindBuffer(GL_SHADER_STORAGE_BUFFER, item);
    glBufferData(GL_SHADER_STORAGE_BUFFER, sizeof price, &price, GL_STATIC_DRAW);
    glBindBufferBase(GL_SHADER_STORAGE_BUFFER, 0, item);
    glGenBuffers(1, &result);
    glBindBuffer(GL_SHADER_STORAGE_BUFFER, result);
    glBufferData(GL_SHADER_STORAGE_BUFFER, sizeof(struct out), NULL, GL_DYNAMIC_READ);
    glBindBufferBase(GL_SHADER_STORAGE_BUFFER, 1, result);

    program = glCreateProgram();
    if (!reload("v1", log, sizeof log)) fail(log);
    glUseProgram(program);
    glUniform1i(glGetUniformLocation(program, "bias"), 7);
    for (int i = 0; i < 3; i++)
        if (frame().word != 1) fail("start");

    int before = count;
    GLuint same = program;
    swap("v2", 2);
    struct out o = frame();
    snprintf(saw, sizeof saw, "the same program object %u, the counter of the application went on from %d to %d, the buffer holds price %g, the uniform set to 7 reads %d",
             same, before, count, o.price, o.bias);
    say("keeps-state", o.price == 5 && o.bias == 7 ? "yes" : o.price == 5 ? "partly" : "no", saw);

    swap("fields", 3);
    GLint held = 0;
    glBindBuffer(GL_SHADER_STORAGE_BUFFER, item);
    glGetBufferParameteriv(GL_SHADER_STORAGE_BUFFER, GL_BUFFER_SIZE, &held);
    int at = offset_of("Item.discount");
    snprintf(saw, sizeof saw, "accepted: the buffer made before stays %d bytes, the new member starts at byte %d, outside it; nothing fills it", held, at);
    say("new-fields", held > at ? "yes" : "no", saw);

    say("loop-moves-on", "not tested", "a shader has no loop that goes on forever; the loop of the application is CPU code that a new shader does not change");

    swap("misfit", 4);
    o = frame();
    int applied = !getenv("NOSWAP") && !reload("broken", log, sizeof log);
    int goes_on = frame().word == 4;
    snprintf(saw, sizeof saw, "a changed type of a buffer member is accepted, int 5 is read as float %g; what is refused is a shader that does not compile (%s), and then the program goes on",
             o.price, applied && goes_on ? "tried" : "not seen");
    say("refuses-misfit", o.price == 5 ? "yes" : "no", saw);

    before = count;
    swap("v1", 1);
    o = frame();
    snprintf(saw, sizeof saw, "no rollback: relinking with the old shader runs the old code, the counter goes on from %d to %d, the buffer holds %g, the uniform reads %d",
             before, count, o.price, o.bias);
    say("way-back", o.price == 5 ? "partly" : "no", saw);
    return 0;
}
