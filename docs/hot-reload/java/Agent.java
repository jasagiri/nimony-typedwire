import java.lang.instrument.Instrumentation;

/** Hands the Instrumentation of the JVM to the program. */
public class Agent {
    public static Instrumentation inst;

    public static void premain(String args, Instrumentation i) {
        inst = i;
    }
}
