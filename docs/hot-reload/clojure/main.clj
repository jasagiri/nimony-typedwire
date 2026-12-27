;; One process for all questions. Each new version is evaluated in the running
;; program, which is what a REPL does with the forms that are sent to it.
(load-file "v1/shop.clj")

(defn say [k answer saw]
  (println (str k "\t" answer "\t" saw))
  (flush))

(defn until [pred what]
  (let [end (+ (System/currentTimeMillis) 20000)]
    (while (not (pred))
      (when (> (System/currentTimeMillis) end)
        (binding [*out* *err*] (println "the new code did not arrive:" what))
        (System/exit 1))
      (Thread/sleep 50))))

(def words {"v1" "old" "v2" "new" "misfit" "misfit"})

(def state (atom {:count 0 :stop false}))
(def body (atom []))
(def calls (atom []))

(defn evaluate [version]
  (when-not (System/getenv "NO_SWAP")
    (load-file (str version "/shop.clj")))
  (until #(= (shop/step state) (words version)) version))

(println "clojure:" (clojure-version))
(println "java:" (System/getProperty "java.version"))

(def cart (shop/->Cart 5))
(future (shop/run state body calls))
(until #(seq @body) "the loop")
(assert (= (shop/step state) "old"))

(let [before (:count @state)]
  (evaluate "v2")
  (let [n (:count @state)]
    (say "keeps-state" (if (and (> n before) (= (:price cart) 5)) "yes" "no")
         (str "the counter went on from " before " to " n ", price " (:price cart)))))

(assert (contains? (shop/->Cart 5 1) :discount))
(let [has (contains? cart :discount)]
  (say "new-fields" (if has "yes" "no")
       (if has
         "the old record has the field"
         (str "a new record has the field, the old one does not and is not an instance of the new class: "
              (instance? shop.Cart cart)))))

(reset! body [])
(reset! calls [])
(until #(> (count @body) 20) "the loop stopped")
(say "loop-moves-on" (if (some #{"new"} @body) "yes" "no")
     (str "the body of the running loop says " (pr-str (distinct @body))
          "; a function it calls through its var says " (pr-str (distinct @calls))))

(try
  (evaluate "misfit")
  (let [a (class (:price cart))
        b (class (:price (shop/->Cart "5")))]
    (say "refuses-misfit" (if (= a b) "yes" "no")
         (str "accepted: price is " (.getSimpleName a) " in the old record and "
              (.getSimpleName b) " in a new one")))
  (catch clojure.lang.Compiler$CompilerException e
    (say "refuses-misfit" "yes" (str "refused: " (ex-message (ex-cause e))))))

(evaluate "v2")
(let [before (:count @state)]
  (evaluate "v1")
  (let [ok (and (= (shop/step state) "old") (> (:count @state) before))]
    (say "way-back" (if ok "partly" "no")
         (str "evaluating the source of the version before runs the old code again, the counter at "
              (:count @state) "; there is no command for it"))))

(swap! state assoc :stop true)
(shutdown-agents)
(System/exit 0)
