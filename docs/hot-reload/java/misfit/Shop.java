import java.util.List;

public class Shop {
    static int calls = 0;

    public static String step(State state) {
        state.count++;
        calls++;
        return "misfit";
    }

    public static int calls() {
        return calls;
    }

    public static void loop(State state, List<String> seen) {
        while (!state.stop) {
            seen.add("misfit");
            state.pause();
        }
    }
}
