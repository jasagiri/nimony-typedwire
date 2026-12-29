# Hot reload in Java

[All languages](../README.md) · Group: Virtual machine

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

On 2026-12-27 a Java program was run on Linux x86-64 with JetBrains Runtime 25.0.5.1 (build 635.117) and `-XX:+AllowEnhancedClassRedefinition`; its classes were replaced with `Instrumentation.redefineClasses`. The same program was also run without that option, which is plain HotSwap. Run it again with `docs/hot-reload/run.sh java`; the code is in [this directory](./).

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | yes | The new method ran; the counter went on from 3 to 4, a static counter of the replaced class too, and the old object kept `price` 5. |
| `new-fields` | yes | The object made before had the new field. It held 0, not the 1 of the initializer, which a new object had. Plain HotSwap refused the change. |
| `loop-moves-on` | no | The running loop went on with the old body. |
| `refuses-misfit` | no | A field changed from `int` to `String` was accepted: the old object held null, a new one the initial value. Plain HotSwap refused the change and the old method went on to run. |
| `way-back` | partly | There is no rollback of its own. Redefining with the kept class files of the first version ran the old code, and the counter went on. |

The answers at a glance are those of the JetBrains Runtime. Not tried: HotswapAgent, JRebel (needs a license) and Spring Boot devtools.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | yes | statics and instances stay |
| Changed types get new fields | yes | JetBrains Runtime; value is zero; not HotSwap |
| A running loop moves on | no | active frames keep old bytecodes |
| Refuses what does not fit | no | JetBrains Runtime accepts it; HotSwap refuses |
| Way back | partly | redefine with the old class files |
| Meant for production | no | purpose is debugging in development |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| JVM HotSwap (Instrumentation.redefineClasses, JDI) | official tool | replaces code, keeps state | Replaces the definitions of loaded classes in a running JVM [^1]. | Part of Java SE 25 [^1]. |
| Enhanced class redefinition (JetBrains Runtime) | third party | replaces code, keeps state | A JVM option, -XX:+AllowEnhancedClassRedefinition, allows wider changes than plain HotSwap [^3]. | Releases 25.0.5.1-b635.117 of 2026-12-07; the 21 line was updated 2026-12-14 [^3]. |
| HotswapAgent | third party | replaces code, keeps state | An agent that works with enhanced class redefinition; the superclass cannot be changed [^4]. | Release 2.0.5 of 2026-11-10 [^5]. |
| JRebel | third party | replaces code, keeps state | Reloads changed classes and keeps existing instances [^7]. | Release 2026.4.2 of 2026-12-01 [^8]. |
| Spring Boot devtools | third party | restarts | Restarts the application using a second class loader [^9]. | In the Spring Boot 4.2.0 documentation; its LiveReload support is deprecated since 4.1.0 [^9]. |

## How it works

- A debugger or an agent sends new class definitions to the JVM, which replaces the old ones [^1].
- Static fields keep their values, no initializers run, and existing instances are not affected [^1].
- Plain HotSwap allows changes to method bodies only [^4].
- A different JVM build or an agent is needed for wider changes [^3][^4].

## Details

- **What is replaced**: Whole class definitions [^1].
- **State**: Static fields keep their values, no initializers run and instances are not affected [^1].
- **Changed types**: Plain HotSwap must not add, remove or rename fields [^2]. The JDI documentation says existing values are kept, new fields get default values and no constructors or initializers run [^10]. JRebel keeps existing instances, but a new instance field is not initialized in them [^7]. HotswapAgent can initialize new static fields; by default adding one runs the whole static initializer again, so side effects repeat [^6].
- **Calls and loops in progress**: Active frames go on with the original bytecodes, so a loop that never returns stays in the old method; new calls use the new method [^1]. A debugger can pop the old frame with popFrames [^10].
- **Old and new code together**: Old bytecodes run in active frames while new calls run the new method [^1]. Such old methods are called obsolete [^10].
- **Unsafe changes**: Plain HotSwap throws an exception for an unsupported change and redefines no class [^1]. It must not add, remove or rename fields or methods, or change signatures, modifiers or inheritance [^2]. Enhanced redefinition lists changing the superclass as unsupported [^4]. After an incompatible anonymous class change, a call can throw an abstract method error [^6].
- **Way back**: unknown: not documented in the sources below
- **Production**: The JVM TI specification gives fix-and-continue debugging in development as the purpose [^2]. JRebel is not recommended for production [^7]. HotswapAgent says its autoHotswap option allows reload even on a production system [^4]. Spring Boot devtools is never meant for production [^9].
- **Platforms**: HotSwap is part of the Java SE instrumentation API [^1]. Enhanced redefinition needs JetBrains Runtime and its option [^3].

## Where Java is ahead

- Java can replace classes through a documented standard API of the platform, used by agents and debuggers [^1][^10].
- Unsupported changes in plain HotSwap fail as a whole and leave the program unchanged [^1].
- With third party tools existing instances stay while classes gain fields, although the new field is not initialized in JRebel [^7].
- The debugger interface can pop frames so that a method runs again [^10].

## Where nimony is ahead

- nimony replaces code in a native program without a virtual machine or an agent, while the Java ways run in a JVM with an API, an agent or a special runtime [^1][^3][^4].
- nimony can add fields to a global of an object type and keep its value, while plain HotSwap cannot add fields [^2].
- nimony refuses a field that has another type, while JetBrains Runtime accepted it in the run above and left null in the old object.
- In nimony a loop can go on in the new version at its next round, while Java active frames keep the original bytecodes [^1].

## Sources

[^1]: [Java SE 25 API, java.lang.instrument.Instrumentation](https://docs.oracle.com/en/java/javase/25/docs/api/java.instrument/java/lang/instrument/Instrumentation.html), Java SE 25
[^2]: [JVM Tool Interface specification, RedefineClasses](https://docs.oracle.com/en/java/javase/25/docs/specs/jvmti.html), Java SE 25
[^3]: [JetBrains Runtime repository](https://github.com/JetBrains/JetBrainsRuntime), 2026-12
[^4]: [HotswapAgent README](https://github.com/HotswapProjects/HotswapAgent)
[^5]: [HotswapAgent releases](https://github.com/HotswapProjects/HotswapAgent/releases), 2026-11-10
[^6]: [HotswapAgent, ClassInit and AnonymousClassPatch README](https://github.com/HotswapProjects/HotswapAgent/blob/master/hotswap-agent-core/src/main/java/org/hotswap/agent/plugin/jvm/README.md)
[^7]: [JRebel FAQ](https://www.jrebel.com/jrebel/learn/faq)
[^8]: [JRebel releases](https://www.jrebel.com/jrebel-releases), 2026-12-01
[^9]: [Spring Boot reference, Developer Tools](https://docs.spring.io/spring-boot/reference/using/devtools.html), 4.2.0
[^10]: [Java SE 25 API, JDI VirtualMachine.redefineClasses](https://docs.oracle.com/en/java/javase/25/docs/api/jdk.jdi/com/sun/jdi/VirtualMachine.html), Java SE 25
