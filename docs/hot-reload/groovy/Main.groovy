// One process for all questions. The methods are replaced through ExpandoMetaClass, by
// scripts that are loaded from files while the program runs.
import java.util.concurrent.CopyOnWriteArrayList

ExpandoMetaClass.enableGlobally()

def say = { key, answer, saw -> println "$key\t$answer\t$saw" }
def noswap = System.getenv('NOSWAP') != null
def loader = new GroovyShell(this.class.classLoader)
def load = { String version ->
    if (!noswap) loader.evaluate(new File("$version/Patch.groovy"))
}
def check = { ok, what -> if (!ok) throw new IllegalStateException("the new code did not arrive: $what") }

println "groovy: ${GroovySystem.version}, ${System.getProperty('java.vm.name')} ${System.getProperty('java.runtime.version')}"

def state = Collections.synchronizedMap([count: 0, stop: false])
def seen = new CopyOnWriteArrayList()
def cart = new Cart()
def worker = Thread.startDaemon { Shop.loop(state, seen) }
def bounced = new CopyOnWriteArrayList()
Thread.startDaemon { { Shop.tail(state, bounced) }.trampoline().call() }
while (seen.isEmpty() || bounced.isEmpty()) sleep 10
3.times { check(Shop.step(state) == 'old', 'start') }

def before = state.count
def own = Shop.calls
load 'v2'
check(Shop.step(state) == 'new', 'v2')
say 'keeps-state', (state.count == before + 1 && Shop.calls == own + 1 && cart.price == 5) ? 'yes' : 'no',
    "the counter of the program went on from $before to ${state.count} and the static one of the replaced class from $own to ${Shop.calls}, price ${cart.price}"

check(new Cart().discount == 1, 'a new object has the property')
if (cart.hasProperty('discount')) {
    say 'new-fields', 'partly', "with a line that adds the property to the metaclass: the old object reads ${cart.discount}"
} else {
    say 'new-fields', 'no', 'the old object has no such property'
}

seen.clear()
bounced.clear()
for (int i = 0; seen.size() < 20; i++) {
    check(i < 1000, 'the loop stopped')
    sleep 10
}
for (int i = 0; bounced.size() < 20; i++) {
    check(i < 1000, 'the tail loop stopped')
    sleep 10
}
say 'loop-moves-on', seen.contains('new') ? 'yes' : 'no',
    "the running while loop goes on with ${seen.toSet()}; a loop written as a tail call of itself by name, with trampoline(), goes on with ${bounced.toSet()}"

try {
    load 'misfit'
    def price = cart.price
    check(price == 'five', 'misfit')
    say 'refuses-misfit', 'no', "accepted: price reads as ${price.getClass().simpleName} ${price}"
} catch (GroovyRuntimeException e) {
    say 'refuses-misfit', 'yes', "refused: ${e.message}"
}

before = state.count
GroovySystem.metaClassRegistry.removeMetaClass(Shop)
GroovySystem.metaClassRegistry.removeMetaClass(Cart)
def word = Shop.step(state)
if (word == 'old' && state.count == before + 1) {
    say 'way-back', 'yes', "removeMetaClass runs the compiled methods again, the counter goes on from $before to ${state.count}"
} else {
    say 'way-back', 'no', "step() returns $word"
}
state.stop = true
