type cart = {price: string, discount: int}

@val external report: (string, int, int, int, cart, cart) => unit = "report"
@val external sleep: (unit => unit, int) => unit = "setTimeout"

// Two counters that this module starts at 0, outside the Hooks: a plain ref, and one that each
// version hands to the next in import.meta.hot.data.
let renders = ref(0)
let handed: unit => int = %raw(`() => (import.meta.hot.data.renders = (import.meta.hot.data.renders ?? 0) + 1)`)

// Never returns, and is not told of a change.
let loop = async () => {
  while true {
    %raw(`globalThis.loopWord = "new"`)
    await Promise.make((done, _) => sleep(() => done(), 20))
  }
}

// Never returns either, but each round starts the next one by looking itself up again.
let again = async () => {
  %raw(`globalThis.againWord = "new"`)
  await Promise.make((done, _) => sleep(() => done(), 20))
  %raw(`globalThis.again()`)
}
%raw(`globalThis.again = again`)

if %raw(`!globalThis.looping`) {
  %raw(`globalThis.looping = true`)
  loop()->ignore
  again()->ignore
}

// Named, so that the arguments of the Hook stay the same: React resets the state when they change.
let initialCart = () => {price: "five", discount: 7}

@react.component
let make = () => {
  let (count, setCount) = React.useState(() => 0)
  let (cart, _) = React.useState(initialCart)
  React.useEffect(() => {
    let id = setInterval(() => setCount(n => n + 1), 100)
    Some(() => clearInterval(id))
  }, [])
  renders := renders.contents + 1
  report("misfit", count, renders.contents, handed(), cart, {price: "five", discount: 7})
  <div> {React.int(count)} </div>
}
