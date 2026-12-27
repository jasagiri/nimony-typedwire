(ns shop)

(defrecord Cart [^String price])

(defn word [] "misfit")

(defn step [state]
  (swap! state update :count inc)
  (word))

(defn run [state body calls]
  (loop []
    (when-not (:stop @state)
      (swap! body conj "misfit")
      (swap! calls conj (word))
      (Thread/sleep 10)
      (recur))))
