# Hot reload in GLSL / HLSL shaders

[All languages](../README.md) · Group: Shaders

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

On 2026-12-27 a GLSL compute shader was replaced by relinking one program object in a running C program, on Linux x86-64 with OpenGL 4.5 of Mesa 25.0.7 and its software renderer llvmpipe. HLSL and Direct3D need Windows and were not run. Run it again with `docs/hot-reload/run.sh glsl-hlsl`; the code is in [this directory](./).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | partly | The counter of the application and the buffer stayed; a uniform that had been set read 0 after the relink. |
| `new-fields` | no | The relink was accepted while the buffer stayed 4 bytes; the new member lies outside it and nothing fills it. |
| `loop-moves-on` | not tested | A shader has no loop that goes on forever, and the loop of the application is CPU code that a new shader does not change. |
| `refuses-misfit` | no | A buffer member changed from `int` to `float` was accepted and the old 5 was read as 7.0e-45. A shader that did not compile was refused and the program went on, but a changed type is not such a case. |
| `way-back` | partly | There is no rollback. Relinking with the old shader ran the old code with the counter and the buffer as they were; uniforms started at 0 again. |

Not tried: keeping a second program object, Unreal Engine and a GPU driver.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | partly | CPU state stays; GL uniforms reset |
| Changed types get new fields | no | application must rebind data itself |
| A running loop moves on | no | only shaders change, not application loops |
| Refuses what does not fit | no | a changed member type is accepted |
| Way back | partly | relink the old shader; uniforms reset |
| Meant for production | partly | API allows it; tools are for development |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| OpenGL relink | language | replaces code, keeps state | The application recompiles and relinks a program object while running [^1][^2]. | Core API, OpenGL 2.0 to 4.6 [^1]. |
| Direct3D 11 and 12 shader objects | language | replaces code, keeps state | The application creates a new shader or pipeline state object and binds it [^3][^4][^5]. | Documentation pages dated 2024 to 2025 [^3][^5]. |
| Unreal Engine recompileshaders | third party | replaces code, keeps state | Recompiles changed shaders in the running editor or game [^6]. | Documentation for Unreal Engine 5.9 [^6]. |
| Visual Studio HLSL edit and apply | official tool | loads new code, new state | Changes shaders in a captured frame only, not in the running application [^7][^8]. | Docs no longer actively maintained; tool supported in VS 2022 [^9]. |

## How it works

- The application watches or is asked to reload, compiles the new source and replaces the GPU program object [^10].
- In OpenGL, a successful relink of the program in use installs the new code at once [^1][^2].
- In Direct3D 12 a pipeline state object cannot be edited, so a new one is created and set [^4][^5].
- The program on the CPU is not changed; only the shader programs are.

## Details

- **What is replaced**: A GL program or program stage; one D3D11 shader; a whole D3D12 pipeline state object [^1][^3][^4][^11].
- **State**: CPU data is untouched, since only GPU objects are replaced. After an OpenGL relink all active uniforms start at zero [^1].
- **Changed types**: Attribute locations may move on relink unless bound [^12]. The application must update its bindings and buffers to match [^10].
- **Calls and loops in progress**: In OpenGL, changing shader objects does not affect the program in use until a relink [^2]. In Direct3D 12 the application must keep objects alive while submitted command lists use them [^13].
- **Old and new code together**: Only while the application keeps both or the GPU still uses the old one [^13].
- **Unsafe changes**: A failed OpenGL link leaves the old executables in use and reports the failure [^1][^2]. Direct3D creation calls return an error code [^5]. A mismatch between a new shader and existing buffers is not documented in the sources below.
- **Way back**: No dedicated rollback; the application can keep the old object and set it again (follows from [^4]).
- **Production**: The API calls are normal run time calls; the reload tools are for development [^6][^8].
- **Platforms**: OpenGL where supported; Direct3D on Windows [^1][^3].

## Where GLSL / HLSL shaders is ahead

- A replacement takes effect in a running application without a reload tool, through the normal graphics API [^1][^2].
- A failed OpenGL relink leaves the previous program running [^1][^2].

## Where nimony is ahead

- nimony replaces the program code on the CPU and can keep and extend its global objects; a shader change does not touch application code [^1][^5].

## Sources

[^1]: [glLinkProgram](https://registry.khronos.org/OpenGL-Refpages/gl4/html/glLinkProgram.xhtml), no date shown
[^2]: [glUseProgram](https://registry.khronos.org/OpenGL-Refpages/gl4/html/glUseProgram.xhtml), no date shown
[^3]: [ID3D11DeviceContext::VSSetShader](https://learn.microsoft.com/en-us/windows/win32/api/d3d11/nf-d3d11-id3d11devicecontext-vssetshader), 2024-02-22
[^4]: [Managing graphics pipeline state in Direct3D 12](https://learn.microsoft.com/en-us/windows/win32/direct3d12/managing-graphics-pipeline-state-in-direct3d-12), 2025-03-11
[^5]: [ID3D12Device::CreateGraphicsPipelineState](https://learn.microsoft.com/en-us/windows/win32/api/d3d12/nf-d3d12-id3d12device-creategraphicspipelinestate), 2024-02-22
[^6]: [Unreal Engine: shader development](https://dev.epicgames.com/documentation/en-us/unreal-engine/shader-development-in-unreal-engine), 5.9
[^7]: [HLSL shader debugger (Visual Studio 2017)](https://learn.microsoft.com/en-us/previous-versions/visualstudio/visual-studio-2017/debugger/graphics/hlsl-shader-debugger), 2024-07-15
[^8]: [Graphics Diagnostics in Visual Studio 2013 Update 3 RC](https://devblogs.microsoft.com/cppblog/graphics-diagnostics-in-visual-studio-2013-update-3-rc/), 2014-07-02
[^9]: [Visual Studio Graphics Diagnostics](https://learn.microsoft.com/en-us/visualstudio/debugger/graphics/visual-studio-graphics-diagnostics?view=vs-2022), 2026-10-08
[^10]: [Hot reloading shaders with DXC](https://wallisc.github.io/rendering/2024/11/15/Hot-Reloading-Shaders-with-DXC.html), 2024-11-15
[^11]: [glUseProgramStages](https://registry.khronos.org/OpenGL-Refpages/gl4/html/glUseProgramStages.xhtml), no date shown
[^12]: [glBindAttribLocation](https://registry.khronos.org/OpenGL-Refpages/gl4/html/glBindAttribLocation.xhtml), no date shown
[^13]: [Creating and recording command lists and bundles](https://learn.microsoft.com/en-us/windows/win32/direct3d12/recording-command-lists-and-bundles), 2025-03-11
