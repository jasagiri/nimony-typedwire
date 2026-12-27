import java.lang.instrument.ClassDefinition
import java.nio.file.{Files, Path}
import java.util.concurrent.CopyOnWriteArrayList
import scala.jdk.CollectionConverters.*

/** One process for all questions. The classes of Shop.scala are redefined with another version of them. */
def say(key: String, answer: String, saw: String): Unit = println(s"$key\t$answer\t$saw")

def swap(version: String): Unit =
  if System.getenv("NOSWAP") == null then
    // the classes that the program has loaded; State does not change
    val classes = Seq(classOf[Cart], Shop.getClass)
    val defs = classes.map(c => ClassDefinition(c, Files.readAllBytes(Path.of("out", version, c.getName + ".class"))))
    Agent.inst.redefineClasses(defs*)

def get(o: AnyRef, name: String): Any =
  val f = o.getClass.getDeclaredField(name)
  f.setAccessible(true)
  f.get(o)

def check(ok: Boolean, what: String): Unit =
  if !ok then throw IllegalStateException(s"the new code did not arrive: $what")

@main def run(): Unit =
  println(s"scala: ${scala.util.Properties.versionNumberString} library, compiler 3.10.1, ${System.getProperty("java.vm.name")} ${System.getProperty("java.runtime.version")}")
  val state = State()
  val seen = CopyOnWriteArrayList[String]()
  val cart = Cart()
  val worker = Thread(() => Shop.loop(state, seen))
  worker.setDaemon(true)
  worker.start()
  val bounced = CopyOnWriteArrayList[String]()
  val tailWorker = Thread(() => Shop.tail(state, bounced).result)
  tailWorker.setDaemon(true)
  tailWorker.start()
  while seen.isEmpty || bounced.isEmpty do Thread.sleep(10)
  for _ <- 1 to 3 do check(Shop.step(state) == "old", "start")

  var before = state.count
  swap("v2")
  check(Shop.step(state) == "new", "v2")
  val kept = state.count == before + 1 && Shop.calls == before + 1 && get(cart, "price") == 5
  say("keeps-state", if kept then "yes" else "no",
    s"the counter went on from $before to ${state.count}, the var of the object Shop is ${Shop.calls}, price ${get(cart, "price")}")

  check(get(Cart(), "discount") == 1, "a new object has the field")
  try
    val value = get(cart, "discount")
    say("new-fields", "yes", s"the old object has the field, holding $value and not the 1 of the initializer, which a new object has")
  catch case _: NoSuchFieldException => say("new-fields", "no", "the old object has no such field")

  seen.clear()
  bounced.clear()
  var tries = 0
  while seen.size < 20 || bounced.size < 20 do
    check(tries < 1000, "the loop stopped")
    tries += 1
    Thread.sleep(10)
  say("loop-moves-on", if seen.contains("new") then "yes" else "no",
    s"the running while loop goes on with ${seen.asScala.toSet.mkString(", ")}; a loop written as a tail call of itself, with TailCalls, goes on with ${bounced.asScala.toSet.mkString(", ")}")

  try
    swap("misfit")
    check(Shop.step(state) == "misfit", "misfit")
    say("refuses-misfit", "no", s"accepted: price is ${get(cart, "price")} in the old object and ${get(Cart(), "price")} in a new one")
  catch case e: (UnsupportedOperationException | LinkageError) =>
    val word = Shop.step(state)
    say("refuses-misfit", if word == "new" then "yes" else "no", s"refused with ${e.getClass.getSimpleName}, step() returns $word")

  before = state.count
  swap("v1")
  val word = Shop.step(state)
  val back = word == "old" && state.count == before + 1
  say("way-back", if back then "partly" else "no",
    if back then s"no rollback of its own: redefining with the kept class files of the first version runs the old code, the counter goes on from $before to ${state.count}"
    else s"step() returns $word")
  state.stop = true
