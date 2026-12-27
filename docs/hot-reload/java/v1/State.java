public class State {
    public volatile int count;
    public volatile boolean stop;

    public void pause() {
        try {
            Thread.sleep(10);
        } catch (InterruptedException e) {
            throw new RuntimeException(e);
        }
    }
}
