## Makes the tables of README.md and README.ja.md from the "At a glance" part of the README.md in
## the directory of each language, so that a fact is written once. summary.ja.tsv has the Japanese for each of the short
## notes; one that is missing or not used any more is an error.
##
##   nim r docs/hot-reload/summary.nim           # writes them
##   nim r docs/hot-reload/summary.nim --check   # exits with 1 if they are out of date

import std / [algorithm, os, strutils, tables]

const
  First = "<!-- made by summary.nim -->"
  Last = "<!-- end -->"
  Groups = ["Native", "Virtual machine", "Image based: Lisp, Smalltalk, Forth", "Functional and logic",
            "Scripting", "Web", "Industrial and database", "Shaders"]
  Questions = ["Keeps the state", "Changed types get new fields", "A running loop moves on",
               "Refuses what does not fit", "Way back", "Meant for production"]
  Answers = ["yes", "partly", "no", "unknown"]
  Japanese = {
    "Language": "言語", "Question": "問い", "nimony": "nimony",
    "The other $1 languages in numbers": "ほかの $1 言語の集計",
    "Native": "ネイティブ", "Virtual machine": "仮想マシン",
    "Image based: Lisp, Smalltalk, Forth": "イメージ型: Lisp・Smalltalk・Forth",
    "Functional and logic": "関数型・論理型", "Scripting": "スクリプト", "Web": "Web",
    "Industrial and database": "産業用・データベース", "Shaders": "シェーダー",
    "Keeps the state": "状態が残る",
    "Changed types get new fields": "変えた型に新しいフィールドが付く",
    "A running loop moves on": "実行中のループが新しいコードへ移る",
    "Refuses what does not fit": "合わない変更を断る",
    "Way back": "前の版へ戻せる", "Meant for production": "本番用",
    "yes": "はい", "partly": "一部", "no": "いいえ", "unknown": "不明"}

type
  Entry = object
    dir, language, group: string
    answers: array[Questions.len, tuple[answer, short: string]]
  Words = object
    ## A text in English -> the same in the language of the page. Empty for the English one.
    file: string
    known: Table[string, string]
    used: Table[string, bool]

proc fail(file, what: string) {.noreturn.} = quit file & ": " & what

proc read(path: string): Entry =
  result = Entry(dir: path.parentDir.extractFilename)
  for line in lines(path):
    if line.startsWith("# Hot reload in "): result.language = line.substr(len("# Hot reload in "))
    let group = line.find("Group: ")
    if group >= 0 and result.group.len == 0: result.group = line.substr(group + len("Group: "))
    if line.startsWith("| "):
      let cells = line.split(" | ")
      let q = Questions.find(cells[0].substr(2))
      if q >= 0:
        if cells.len != 3 or cells[1] notin Answers: fail result.dir, "cannot read: " & line
        if result.answers[q].answer.len > 0: fail result.dir, "answered twice: " & Questions[q]
        result.answers[q] = (cells[1], cells[2].strip(leading = false, chars = {' ', '|'}))
  if result.language.len == 0: fail result.dir, "no title"
  if result.group notin Groups: fail result.dir, "unknown group: " & result.group
  for q, a in result.answers:
    if a.answer.len == 0: fail result.dir, "no answer: " & Questions[q]

proc japanese(file: string): Words =
  result = Words(file: file.extractFilename, known: Japanese.toTable)
  for line in lines(file):
    let f = line.split('\t')
    if f.len != 2 or f[1].len == 0: fail result.file, "cannot read: " & line
    if result.known.hasKeyOrPut(f[0], f[1]): fail result.file, "twice: " & f[0]

proc tr(w: var Words; text: string): string =
  if w.file.len == 0: return text
  if text notin w.known: fail w.file, "no translation: " & text
  w.used[text] = true
  result = w.known.getOrDefault(text)

proc row(e: Entry; w: var Words): string =
  result = "| [" & e.language & "](" & e.dir & "/README.md)"
  for a in e.answers: result.add " | " & (if a.answer == "yes": "**" & w.tr("yes") & "**" else: w.tr(a.answer)) & ": " & w.tr(a.short)
  result.add " |\n"

proc tables(entries: seq[Entry]; w: var Words): string =
  var head = "| " & w.tr("Language")
  for q in Questions: head.add " | " & w.tr(q)
  head.add " |\n" & "|---".repeat(Questions.len + 1) & "|\n"
  var others = 0
  var count: array[Questions.len, array[Answers.len, int]]
  result = "## " & w.tr("nimony") & "\n\n" & head
  for e in entries:
    if e.dir == "nimony": result.add row(e, w)
    else:
      inc others
      for q, a in e.answers: inc count[q][Answers.find(a.answer)]
  result.add "\n## " & w.tr("The other $1 languages in numbers") % $others & "\n\n| " & w.tr("Question")
  for a in Answers: result.add " | " & w.tr(a)
  result.add " |\n" & "|---".repeat(Answers.len + 1) & "|\n"
  for q in 0 ..< Questions.len: result.add "| " & w.tr(Questions[q]) & " | " & count[q].join(" | ") & " |\n"
  for g in Groups:
    result.add "\n## " & w.tr(g) & "\n\n" & head
    for e in entries:
      if e.group == g and e.dir != "nimony": result.add row(e, w)

proc update(readme: string; entries: seq[Entry]; w: var Words; check: bool) =
  let name = readme.extractFilename
  let text = readFile(readme)
  let first = text.find(First)
  let last = text.find(Last)
  if first < 0 or last < first: fail name, "the place for the tables is missing"
  let now = text.substr(0, first + First.len - 1) & "\n" & tables(entries, w) & text.substr(last)
  for k in w.known.keys:
    if k notin w.used: fail w.file, "not used: " & k
  if not check: writeFile readme, now
  elif now != text: fail name, "the tables are out of date: nim r docs/hot-reload/summary.nim"

proc main() =
  let check = paramCount() == 1 and paramStr(1) == "--check"
  if paramCount() > 0 and not check: quit "usage: summary [--check]"
  let dir = currentSourcePath().parentDir
  var entries: seq[Entry] = @[]
  for path in walkDirs(dir / "*"):
    if not fileExists(path / "README.md"): fail path.extractFilename, "no README.md"
    entries.add read(path / "README.md")
  entries.sort(proc (a, b: Entry): int = cmpIgnoreCase(a.language, b.language))
  var english = Words()
  update dir / "README.md", entries, english, check
  var words = japanese(dir / "summary.ja.tsv")
  update dir / "README.ja.md", entries, words, check
  if check: echo "summary ok: ", entries.len, " languages"

main()
