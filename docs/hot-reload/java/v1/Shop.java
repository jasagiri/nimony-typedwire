import java.util.List;

public class Shop {
    static int calls = 0;

    public static String step(State state) {
        state.count++;
        calls++;
        return "old";
    }

    public static int calls() {
        return calls;
    }

    public static void loop(State state, List<String> seen) {
        while (!state.stop) {
            seen.add("old");
            state.pause();
        }
    }
}
