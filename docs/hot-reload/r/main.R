# One process for all questions. source runs shop.R again in the same session.
say <- function(key, answer, saw) cat(key, "\t", answer, "\t", saw, "\n", sep = "")

# Saves another version over shop.R, sources it and checks that a call runs it.
save_version <- function(version) {
  stopifnot(file.copy(file.path(version, "shop.R"), "shop.R", overwrite = TRUE))
  source("shop.R")
  word <- switch(version, v1 = "old", v2 = "new", version)
  got <- step(state)
  if (got != word) stop("the new code did not arrive: ", version, " answers ", got)
}

invisible(file.copy("v1/shop.R", "shop.R", overwrite = TRUE))
source("shop.R")
cat("r: ", R.version$major, ".", R.version$minor, "\n", sep = "")
state <- new.env()
state$count <- 0
state$stop <- FALSE
state$seen <- character()
cart <- new_cart()
stopifnot(step(state) == "old")

# The loop runs here and the new version is sourced from inside it.
round <- 0
run_loop(state, function() {
  round <<- round + 1
  if (round == 1) {
    before <<- state$count
    calls_before <- calls
    made_before <<- made
    save_version("v2")
    made_after <<- made
    own <<- if (calls > calls_before) "went on" else
      sprintf("started again (%d before, %d after)", calls_before, calls)
    from_new <<- length(state$seen)
  }
  if (round > 20) state$stop <- TRUE
})
stopifnot(length(state$seen) > 20)

kept <- state$count > before && cart$price == 5
say("keeps-state", if (!kept) "no" else if (made_after > made_before) "yes" else "partly", sprintf(
  "the counter elsewhere went on from %d to %d, price %d; the counter of the file, set only if exists() says it is not there, went from %d to %d; one set with a plain <- %s",
  before, state$count, cart$price, made_before, made_after, own))

stopifnot(new_cart()$discount == 1)
say("new-fields", if (is.null(cart$discount)) "no" else "yes",
  paste("a new object has discount 1, the old one reads", deparse(cart$discount)))

after <- sort(unique(state$seen[-seq_len(from_new)]))
# The same change under a loop that ends each round with Tailcall.
save_version("v1")
state$stop <- FALSE
state$seen <- character()
rounds <- 0
again_from <- 0
run_again(state, function() {
  rounds <<- rounds + 1
  if (rounds == 1) {
    save_version("v2")
    again_from <<- length(state$seen)
  }
  if (rounds >= 20000) state$stop <- TRUE
})
stopifnot(length(state$seen) == 20000)
moved <- "new" %in% state$seen[-seq_len(again_from)]
say("loop-moves-on", if ("new" %in% after) "yes" else if (moved) "partly" else "no",
  paste0("the loop goes on with [", paste(after, collapse = ","), "]; one written with Tailcall ",
    if (moved) "moves on, and ran 20000 rounds" else "stays"))
save_version("v2")

save_version("misfit")
kinds <- c(class(cart$price), class(new_cart()$price))
say("refuses-misfit", if (kinds[1] == kinds[2]) "yes" else "no",
  sprintf("accepted: price is %s in the old object and %s in a new one", kinds[1], kinds[2]))

save_version("v2")
before <- state$count
save_version("v1")
say("way-back", if (state$count > before) "partly" else "no", sprintf(
  "sourcing the old file again runs the old code with the count of now (%d); there is no command for it", state$count))

# Also observed: a file with a syntax error after a good line.
cat('calls <- -1\nstep <- function(\n', file = "shop.R")
refused <- inherits(try(source("shop.R"), silent = TRUE), "try-error")
cat("also\t", if (refused && calls >= 0) "a file with a syntax error was refused and none of it ran" else
  "a file with a syntax error was partly run", "\n", sep = "")
