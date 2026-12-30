## Makes the tables of README.md and README.ja.md from the "At a glance" part of the README.md in
## the directory of each language, so that a fact is written once. summary.ja.tsv has the Japanese for each of the short
## notes; one that is missing or not used any more is an error.
##
## What other languages can do and nimony cannot, or not yet, is in ahead.tsv: the state, what it is and
## what there is to say about it in English, the same in Japanese, and the directories of the languages.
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
  AheadNote = "What the pages of the languages name as their lead (as of 2026-12-27), and what nimony has for it as of " &
    "2026-12-30. \"with a planned change\" means that there is a branch for it; it is not published, " &
    "and it is not decided which of these changes will come ([list](nimony/README.md#planned-changes)). A language whose " &
    "tools are released is ahead of a proposal by that alone; the tables leave this out."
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
    "nimony with the planned changes": "nimony (予定の変更が入った後)",
    "What other languages have, and nimony's answer": "ほかの言語にあるものと nimony の対応",
    AheadNote: "各言語のページの「進んでいる点」(2026-12-27 の時点) をまとめ、2026-12-30 の nimony での対応を書いた表です。**予定の変更が入れば対応**は、別の枝で作ってあり、まだ公開しておらず、どれが入るかは決まっていないものです ([一覧](nimony/README.md#planned-changes)、英語)。公開済みの道具がある言語は、それだけでも提案の段階の nimony より進んでいますが、その点は表に入れていません。",
    "There is a solution": "解決策がある", "Not possible": "対応できない", "Not examined yet": "まだ調べていない",
    "What it is": "できること", "State": "状態", "How": "方法", "Why": "理由", "What we know": "分かっていること",
    "Languages": "言語",
    "in the pull request": "**提案中の PR で対応**",
    "with a planned change": "**予定の変更が入れば対応**",
    "written in the program": "**プログラムで書けば対応**",
    "yes": "はい", "partly": "一部", "no": "いいえ", "unknown": "不明"}

  Planned = "## With the planned changes"   ## the second table of answers on the page of nimony
  Solved = {"now": "in the pull request", "planned": "with a planned change", "program": "written in the program"}
  NotSolved = {"impossible": ("Not possible", "Why"), "open": ("Not examined yet", "What we know")}

type
  Ahead = object
    state: string
    en, ja: tuple[what, how: string]
    dirs: seq[string]
  Entry = object
    dir, language, group: string
    answers: array[Questions.len, tuple[answer, short: string]]
  Words = object
    ## A text in English -> the same in the language of the page. Empty for the English one.
    file: string
    known: Table[string, string]
    used: Table[string, bool]

proc fail(file, what: string) {.noreturn.} = quit file & ": " & what

proc read(path: string; planned = false): Entry =
  ## `planned`: the answers behind `Planned`, else those before it.
  result = Entry(dir: path.parentDir.extractFilename)
  var behind = false
  for line in lines(path):
    if line == Planned: behind = true
    if line.startsWith("# Hot reload in "): result.language = line.substr(len("# Hot reload in "))
    let group = line.find("Group: ")
    if group >= 0 and result.group.len == 0: result.group = line.substr(group + len("Group: "))
    if line.startsWith("| ") and behind == planned:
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

proc readAhead(file: string; entries: seq[Entry]): seq[Ahead] =
  result = @[]
  var seen = initTable[string, bool]()
  for line in lines(file):
    let f = line.split('\t')
    if f.len != 6 or f.find("") >= 0: fail "ahead.tsv", "cannot read: " & line
    let a = Ahead(state: f[0], en: (f[1], f[2]), ja: (f[3], f[4]), dirs: f[5].split(' '))
    if a.state notin Solved.toTable and a.state notin NotSolved.toTable: fail "ahead.tsv", "unknown state: " & line
    for d in a.dirs:
      seen[d] = true
      var known = false
      for e in entries: known = known or e.dir == d
      if not known: fail "ahead.tsv", "no such directory: " & d
    result.add a
  for e in entries:
    let page = readFile(currentSourcePath().parentDir / e.dir / "README.md")
    if e.dir notin seen and e.dir notin ["nimony", "idris", "pony"] and " is ahead" in page:
      fail "ahead.tsv", "nothing about " & e.dir

proc ahead(items: seq[Ahead]; entries: seq[Entry]; w: var Words): string =
  proc line(a: Ahead; state: string; japanese: bool): string =
    let (what, how) = if japanese: a.ja else: a.en
    var names: seq[string] = @[]
    for e in entries:
      if e.dir in a.dirs: names.add "[" & e.language.split(" (")[0] & "](" & e.dir & "/README.md)"
    result = "| " & what & " | " & (if state.len > 0: state & " | " else: "") & how & " | " & names.join(", ") & " |\n"
  let ja = w.file.len > 0
  result = "\n## " & w.tr("What other languages have, and nimony's answer") & "\n\n" & w.tr(AheadNote) & "\n\n### " & w.tr("There is a solution") & "\n\n| " &
    w.tr("What it is") & " | " & w.tr("State") & " | " & w.tr("How") & " | " & w.tr("Languages") & " |\n|---|---|---|---|\n"
  for (state, text) in Solved:
    for a in items:
      if a.state == state: result.add line(a, w.tr(text), ja)
  for (state, texts) in NotSolved:
    result.add "\n### " & w.tr(texts[0]) & "\n\n| " & w.tr("What it is") & " | " & w.tr(texts[1]) & " | " &
      w.tr("Languages") & " |\n|---|---|---|\n"
    for a in items:
      if a.state == state: result.add line(a, "", ja)

proc row(e: Entry; w: var Words): string =
  result = "| [" & e.language & "](" & e.dir & "/README.md)"
  for a in e.answers: result.add " | " & (if a.answer == "yes": "**" & w.tr("yes") & "**" else: w.tr(a.answer)) & ": " & w.tr(a.short)
  result.add " |\n"

proc tables(entries: seq[Entry]; planned: Entry; items: seq[Ahead]; w: var Words): string =
  var head = "| " & w.tr("Language")
  for q in Questions: head.add " | " & w.tr(q)
  head.add " |\n" & "|---".repeat(Questions.len + 1) & "|\n"
  var others = 0
  var count: array[Questions.len, array[Answers.len, int]]
  result = "## " & w.tr("nimony") & "\n\n" & head
  for e in entries:
    if e.dir == "nimony":
      result.add row(e, w)
      var later = planned
      later.language = w.tr(planned.language)
      result.add row(later, w)
    else:
      inc others
      for q, a in e.answers: inc count[q][Answers.find(a.answer)]
  result.add "\n## " & w.tr("The other $1 languages in numbers") % $others & "\n\n| " & w.tr("Question")
  for a in Answers: result.add " | " & w.tr(a)
  result.add " |\n" & "|---".repeat(Answers.len + 1) & "|\n"
  for q in 0 ..< Questions.len: result.add "| " & w.tr(Questions[q]) & " | " & count[q].join(" | ") & " |\n"
  result.add ahead(items, entries, w)
  for g in Groups:
    result.add "\n## " & w.tr(g) & "\n\n" & head
    for e in entries:
      if e.group == g and e.dir != "nimony": result.add row(e, w)

proc update(readme: string; entries: seq[Entry]; planned: Entry; items: seq[Ahead]; w: var Words; check: bool) =
  let name = readme.extractFilename
  let text = readFile(readme)
  let first = text.find(First)
  let last = text.find(Last)
  if first < 0 or last < first: fail name, "the place for the tables is missing"
  let now = text.substr(0, first + First.len - 1) & "\n" & tables(entries, planned, items, w) & text.substr(last)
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
  var planned = read(dir / "nimony/README.md", planned = true)
  planned.language = "nimony with the planned changes"
  let items = readAhead(dir / "ahead.tsv", entries)
  var english = Words()
  update dir / "README.md", entries, planned, items, english, check
  var words = japanese(dir / "summary.ja.tsv")
  update dir / "README.ja.md", entries, planned, items, words, check
  if check: echo "summary ok: ", entries.len, " languages"

main()
