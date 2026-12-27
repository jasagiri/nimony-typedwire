#!/bin/bash
# The enhanced class redefinition of the JetBrains Runtime answers the questions;
# the same program on the same runtime without the option shows plain HotSwap.
set -e
cp="out/main:out/v1:agent.jar"
java -XX:+AllowEnhancedClassRedefinition -javaagent:agent.jar -cp "$cp" Main
java -javaagent:agent.jar -cp "$cp" Main plain
