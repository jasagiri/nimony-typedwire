# Package
version       = "0.1.0"
author        = "jasagiri"
description   = "Typed values between nimony programs and between versions of one: shapes are compared before the first value is sent"
license       = "Apache-2.0"
srcDir        = "src"

# This is a nimony library; Nim 2 does not compile it.
task test, "Run the tests; NIMONY names the compiler":
  exec "./test.sh " & getEnv("NIMONY", "nimony")
