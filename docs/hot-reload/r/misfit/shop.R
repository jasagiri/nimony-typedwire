# The functions of the program. The program sources this file again after a change.
calls <- 0 # set at the top level of the sourced file

if (!exists("made")) made <- 0 # the same, but kept when the file is sourced again

new_cart <- function() structure(list(price = c("5", "EUR")), class = "cart")

step <- function(state) {
  calls <<- calls + 1
  made <<- made + 1
  state$count <- state$count + 1
  "misfit"
}

# Never returns until told to; calls wait each round.
run_loop <- function(state, wait) {
  while (!state$stop) {
    state$seen <- c(state$seen, "misfit")
    wait()
  }
}

# A loop written for a change: Tailcall looks the function up again and takes no stack.
run_again <- function(state, wait) {
  if (state$stop) return(invisible())
  state$seen <- c(state$seen, "misfit")
  wait()
  Tailcall(run_again, state, wait)
}
