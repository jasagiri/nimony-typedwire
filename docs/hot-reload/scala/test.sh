#!/bin/bash
# The enhanced class redefinition of the JetBrains Runtime answers the questions.
exec java -XX:+AllowEnhancedClassRedefinition -javaagent:agent.jar -cp out/main:out/v1:agent.jar:out/scala-library.jar run
