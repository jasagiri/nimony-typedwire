#!/bin/bash
# OpenGL relink of one program object, on the software renderer of Mesa.
export LIBGL_ALWAYS_SOFTWARE=1
exec ./host
