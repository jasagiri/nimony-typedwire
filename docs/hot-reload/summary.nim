## Makes the tables of README.md from the "At a glance" part of the other files, so that a
## fact is written once.
##
##   nim r docs/hot-reload/summary.nim           # writes them
##   nim r docs/hot-reload/summary.nim --check   # exits with 1 if they are out of date

import std / [algorithm, os, strutils]

const
  First = "<!-- made by summary.nim -->"
  Last = "<!-- end -->"
  Groups = ["Native", "Virtual machine", "Image based: Lisp, Smalltalk, Forth", "Functional and logic",
            "Scripting", "Web", "Industrial and database", "Shaders"]
  Questions = ["Keeps the state", "Changed types get new fields", "A running loop moves on",
               "Refuses what does not fit", "Way back", "Meant for production"]
  Answers = ["yes", "partly", "no", "unknown"]

type Entry = object
  file, language, group: string
  answers: array[Questions.len, tuple[answer, short: string]]

proc fail(file, what: string) {.noreturn.} = quit file & ": " & what

proc read(path: string): Entry =
  result = Entry(file: path.extractFilename)
  for line in lines(path):
    if line.startsWith("# Hot reload in "): result.language = line.substr(len("# Hot reload in "))
    let group = line.find("Group: ")
    if group >= 0 and result.group.len == 0: result.group = line.substr(group + len("Group: "))
    if line.startsWith("| "):
      let cells = line.split(" | ")
      let q = Questions.find(cells[0].substr(2))
      if q >= 0:
        if cells.len != 3 or cells[1] notin Answers: fail result.file, "cannot read: " & line
        if result.answers[q].answer.len > 0: fail result.file, "answered twice: " & Questions[q]
        result.answers[q] = (cells[1], cells[2].strip(leading = false, chars = {' ', '|'}))
  if result.language.len == 0: fail result.file, "no title"
  if result.group notin Groups: fail result.file, "unknown group: " & result.group
  for q, a in result.answers:
    if a.answer.len == 0: fail result.file, "no answer: " & Questions[q]

proc row(e: Entry): string =
  result = "| [" & e.language & "](" & e.file & ")"
  for a in e.answers: result.add " | " & (if a.answer == "yes": "**yes**" else: a.answer) & ": " & a.short
  result.add " |\n"

proc tables(entries: seq[Entry]): string =
  let head = "| Language | " & Questions.join(" | ") & " |\n" & "|---".repeat(Questions.len + 1) & "|\n"
  var others = 0
  var count: array[Questions.len, array[Answers.len, int]]
  result = "## nimony\n\n" & head
  for e in entries:
    if e.file == "nimony.md": result.add row(e)
    else:
      inc others
      for q, a in e.answers: inc count[q][Answers.find(a.answer)]
  result.add "\n## The other " & $others & " languages in numbers\n\n| Question | " & Answers.join(" | ") & " |\n" &
    "|---".repeat(Answers.len + 1) & "|\n"
  for q in 0 ..< Questions.len: result.add "| " & Questions[q] & " | " & count[q].join(" | ") & " |\n"
  for g in Groups:
    result.add "\n## " & g & "\n\n" & head
    for e in entries:
      if e.group == g and e.file != "nimony.md": result.add row(e)

proc main() =
  let dir = currentSourcePath().parentDir
  var entries: seq[Entry] = @[]
  for path in walkFiles(dir / "*.md"):
    if path.extractFilename != "README.md": entries.add read(path)
  entries.sort(proc (a, b: Entry): int = cmpIgnoreCase(a.language, b.language))
  let readme = dir / "README.md"
  let text = readFile(readme)
  let first = text.find(First)
  let last = text.find(Last)
  if first < 0 or last < first: fail "README.md", "the place for the tables is missing"
  let now = text.substr(0, first + First.len - 1) & "\n" & tables(entries) & text.substr(last)
  if paramCount() == 1 and paramStr(1) == "--check":
    if now != text: fail "README.md", "the tables are out of date: nim r docs/hot-reload/summary.nim"
    echo "summary ok: ", entries.len, " languages"
  elif paramCount() == 0: writeFile readme, now
  else: quit "usage: summary [--check]"

main()
