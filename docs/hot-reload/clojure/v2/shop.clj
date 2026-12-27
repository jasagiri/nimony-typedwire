(ns shop)

(defrecord Cart [^long price ^long discount])

(defn word [] "new")

(defn step [state]
  (swap! state update :count inc)
  (word))

(defn run [state body calls]
  (loop []
    (when-not (:stop @state)
      (swap! body conj "new")
      (swap! calls conj (word))
      (Thread/sleep 10)
      (recur))))
