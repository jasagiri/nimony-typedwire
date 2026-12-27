import java.lang.instrument.ClassDefinition;
import java.lang.reflect.Field;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.TreeSet;
import java.util.concurrent.CopyOnWriteArrayList;

/**
 * One process for all questions. The classes Cart and Shop are redefined with the class files
 * of another version through java.lang.instrument.Instrumentation.redefineClasses.
 */
public class Main {
    static final boolean NOSWAP = System.getenv("NOSWAP") != null;

    static void say(String key, String answer, String saw) {
        System.out.println(key + "\t" + answer + "\t" + saw);
    }

    static void swap(String version) throws Exception {
        if (NOSWAP) return;
        List<ClassDefinition> defs = new ArrayList<>();
        for (Class<?> c : new Class<?>[] {Cart.class, Shop.class}) {
            byte[] bytes = Files.readAllBytes(Path.of("out", version, c.getName() + ".class"));
            defs.add(new ClassDefinition(c, bytes));
        }
        Agent.inst.redefineClasses(defs.toArray(new ClassDefinition[0]));
    }

    static Object get(Object o, String name) throws Exception {
        Field f = o.getClass().getDeclaredField(name);
        f.setAccessible(true);
        return f.get(o);
    }

    static void check(boolean ok, String what) {
        if (!ok) throw new IllegalStateException("the new code did not arrive: " + what);
    }

    /** What plain HotSwap, without the option of the JetBrains Runtime, does with a changed class. */
    static void plain() throws Exception {
        State state = new State();
        check(Shop.step(state).equals("old"), "start");
        for (String version : new String[] {"v2", "misfit"}) {
            try {
                swap(version);
                System.out.println("plain: " + version + " was accepted");
            } catch (UnsupportedOperationException e) {
                System.out.println("plain: " + version + " was refused, step() still returns "
                        + Shop.step(state) + ": " + e.getMessage());
            }
        }
    }

    public static void main(String[] args) throws Exception {
        if (args.length > 0) {
            plain();
            return;
        }
        System.out.println("java: " + System.getProperty("java.vm.name") + " " + System.getProperty("java.runtime.version"));
        State state = new State();
        CopyOnWriteArrayList<String> seen = new CopyOnWriteArrayList<>();
        Cart cart = new Cart();
        Thread worker = new Thread(() -> Shop.loop(state, seen));
        worker.setDaemon(true);
        worker.start();
        while (seen.isEmpty()) Thread.sleep(10);
        for (int i = 0; i < 3; i++) check(Shop.step(state).equals("old"), "start");

        int before = state.count;
        swap("v2");
        check(Shop.step(state).equals("new"), "v2");
        boolean kept = state.count == before + 1 && Shop.calls() == before + 1 && get(cart, "price").equals(5);
        say("keeps-state", kept ? "yes" : "no", "the counter went on from " + before + " to " + state.count
                + ", the static counter is " + Shop.calls() + ", price " + get(cart, "price"));

        check(get(new Cart(), "discount").equals(1), "a new object has the field");
        try {
            Object value = get(cart, "discount");
            say("new-fields", "yes", "the old object has the field, holding " + value
                    + " and not the 1 of the initializer, which a new object has");
        } catch (NoSuchFieldException e) {
            say("new-fields", "no", "the old object has no such field");
        }

        seen.clear();
        for (int i = 0; seen.size() < 20; i++) {
            check(i < 1000, "the loop stopped");
            Thread.sleep(10);
        }
        say("loop-moves-on", seen.contains("new") ? "yes" : "no", "the loop goes on with " + new TreeSet<>(seen));

        try {
            swap("misfit");
            check(Shop.step(state).equals("misfit"), "misfit");
            say("refuses-misfit", "no", "accepted: price is " + get(cart, "price")
                    + " in the old object and " + get(new Cart(), "price") + " in a new one");
        } catch (UnsupportedOperationException | LinkageError e) {
            String word = Shop.step(state);
            say("refuses-misfit", word.equals("new") ? "yes" : "no",
                    "refused with " + e.getClass().getSimpleName() + ", step() returns " + word);
        }

        before = state.count;
        swap("v1");
        String word = Shop.step(state);
        boolean back = word.equals("old") && state.count == before + 1;
        say("way-back", back ? "partly" : "no", back
                ? "no rollback of its own: redefining with the kept class files of the first version runs the old code, "
                        + "the counter goes on from " + before + " to " + state.count
                : "step() returns " + word);
        state.stop = true;
    }
}
