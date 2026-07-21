# Keeping a course book and its slides in sync

Research summary, 2026-07-21. Compiled to inform whether and how `rithmatist`
should generate teaching slides from a course book.

**Decisions taken off the back of this research** are recorded in
[Design conclusions](#design-conclusions) at the end. In short: notes-first,
slides in a separate repository, structure generated but prose written by hand,
LLM summarisation deferred.

A note on confidence. Findings marked **[verified]** were confirmed by
rendering test projects on Quarto 1.9.36 or by reading repository contents
directly. Findings marked **[reported]** come from documentation, issue threads
or blog posts and are quoted rather than independently reproduced. One finding
is marked **[inferred]** and is flagged as such.

---

## 1. The blocking technical constraint

**Quarto book projects cannot produce revealjs.** [verified]

```
WARN: The revealjs format is not supported by book projects
```

This is a warning rather than an error, so Quarto silently drops the format and
produces no slides at all. In [quarto-cli discussion
#1433](https://github.com/quarto-dev/quarto-cli/discussions/1433) a maintainer
acknowledged it "should probably be an error, because Quarto doesn't go on to
execute any code chunks or produce any output files", described the limitation
as "unfortunate", and offered no native fix — only the workarounds of
temporarily renaming `_quarto.yml` or staging presentations in another
directory.

Book projects also **hard-ignore any file not listed in `chapters:`**, even when
given an explicit `project: render:` override. [verified] The chapter list is
authoritative, so slides can never ride along inside a book project.

This is a regression from R Markdown, where the same author in #1433 achieved
the pairing with a Makefile: `bookdown::render_book()` for the book, and
`rmarkdown::render()` per chapter for the slides.

### Consequences for project structure

Three ways out, in increasing order of separation:

1. **`type: website` instead of `type: book`**, with a directory-scoped
   `slides/_metadata.yml` applying `format: revealjs` to everything beneath
   `slides/`. [verified] — renders book and decks in one pass, one config file,
   no profiles. Costs chapter numbering, cross-chapter references, and
   single-file PDF/EPUB.
2. **Two Quarto profiles** in one repo. Works, but the book render **destroys
   `docs/slides`** on a subsequent pass, so order matters. [verified] Profiles
   also merge with the base `_quarto.yml`, so a `format:` block there leaks into
   the slides profile and causes a hard `NotFound ... rename` crash when html
   and revealjs both claim `index.html`. [verified]
3. **Separate repositories.** Sidesteps the constraint entirely — the book
   remains a book project with full PDF support, and the slides project has no
   book constraints to violate.

Option 3 is what this package will assume. See §6.

### Authoring traps a generator should make impossible

- **`when-format="html"` also matches revealjs.** [verified] The
  [alias table](https://quarto.org/docs/authoring/conditional.html) expands
  `html` to `html*, epub*, revealjs, dashboard, email`. Book-only content
  therefore needs `unless-format="revealjs"`; the naive idiom leaks into decks.
  Independently reported in
  [discussion #3215](https://github.com/quarto-dev/quarto-cli/discussions/3215).
- **Include paths resolve relative to the including document.**
  [Docs.](https://quarto.org/docs/authoring/includes.html) A fragment shared by
  `intro.qmd` and `slides/intro.qmd` needs different relative paths from each.
  Included files must also contain no YAML block.
- **The `##` heading collision is not a problem.** [verified] A `##` inside a
  `.content-visible when-format="revealjs"` div still produces a genuine
  top-level slide `<section>`, and `.content-hidden when-format="revealjs"`
  around a `##` removes the slide cleanly with no empty leftover. Per-format
  headings work from one source without touching `slide-level`. This was
  expected to be the deepest obstacle and turned out not to be one.

---

## 2. What exists already

**Nothing does book↔slides transpilation or sync.** [verified] Checked
R-universe, the Quarto extensions listing, and awesome-quarto. `rUM::write_slides()`
is a template scaffolder, not a converter. `quartify` converts R scripts to qmd,
unrelated.

Closest prior art:

- [db7-coursenotes/QuorseNotes](https://github.com/db7-coursenotes/QuorseNotes)
  (Devan Becker, Wilfrid Laurier) — "Course notes and slides in the same file,
  facilitated by Quarto". Shared `_quarto.yml` plus `_quarto-slides.yml`
  (beamer) and `_quarto-book.yml`, with content differences via
  `::: {.content-visible when-profile="book"}`. Presented as an
  [ECOTS 2024 workshop](https://www.causeweb.org/cause/ecots/ecots24/program/workshops/becker).
- [ruboerner/quarto_book_slides_template](https://github.com/ruboerner/quarto_book_slides_template)
  — same pattern driven by a Makefile: `quarto render --no-clean` for the book,
  then `quarto render --profile slides -t revealjs` per chapter.
- [UtrechtUniversity/rdm-quarto-workshop-template](https://github.com/UtrechtUniversity/rdm-quarto-workshop-template)
  — website-as-book with `slides/_metadata.yml`, but hand-maintains parallel
  files rather than sharing source. Zero stars; a template, not tooling.
- [babelquarto](https://github.com/ropensci-review-tools/babelquarto) (rOpenSci)
  — unrelated in purpose (multilingual books), but a useful architectural
  precedent for an R package that manipulates Quarto book config.

So the mechanisms exist and are documented; nobody has packaged the convention.

---

## 3. What educators actually do

Ten course repositories were inspected directly. [verified] **The dominant
pattern is deliberate separation, not syncing.**

| Author / project | Structure | Sharing |
|---|---|---|
| [Andrew Heiss](https://github.com/andrewheiss/evalsp25.classes.andrewheiss.com) | `content/NN-content.qmd` (Quarto) + `slides/NN-slides.Rmd` (xaringan) — different technologies | None. Content pages *embed* decks via `slide_buttons()` / `slide_frame()` helpers in `R/slide-things.R` |
| [rstudio-education/datascience-box](https://github.com/rstudio-education/datascience-box) | Website about *how to teach the course*; ~30 xaringan decks under `course-materials/_slides/` | None — different documents about different things |
| [rstudio-education/stat545](https://github.com/rstudio-education/stat545) | Book only | No slides directory exists |
| [welcome-to-the-tidyverse](https://github.com/rstudio-education/welcome-to-the-tidyverse) | Per module: slides as **PDF with no source** + exercises `.Rmd` | No long-form notes at all |
| [Emi Tanaka](https://github.com/emitanaka/workshop-intro-stats) | Quarto *website* with parallel `slides/`, `exercises/`, `games/` | Small underscore-prefixed fragments (`_learning-objectives.qmd`) only |
| [Danielle Navarro](https://github.com/djnavarro) | Every talk its own repo, disconnected from her book | Maximal separation |
| [carpentries/workbench-template-rmd](https://github.com/carpentries/workbench-template-rmd) | `episodes/`, `instructors/`, `learners/` | **No slides directory, by design** |

Heiss's approach is the notable one: *link, don't sync*, sustained across many
course-years. His content page and slide file for the same week share nothing
but a title string.

---

## 4. The pedagogical case against

This is the strongest body of evidence found, and it argues against automated
prose→slide generation specifically.

### The "slideument"

Term coined by Garr Reynolds; the crispest articulation is
[Martin Fowler's](https://martinfowler.com/bliki/Slideument.html). A standalone
document and a live-presentation visual aid impose different requirements, and
"you can't satisfy them both". With a presenter speaking, an audience given
text-heavy slides "ends up both reading and listening — and usually not
concentrating properly on either". Fowler's prescription is two artifacts, and
in his own practice he directs audiences to articles on his site rather than
distributing decks.

### The Carpentries reject slides outright

On documented pedagogical grounds
([instructor notes](https://carpentries.github.io/instructor-training/instructor/instructor-notes.html)):
live coding paces the instructor to the learners; a fixed deck constrains useful
detours; and **"slides are good for nouns, but not for verbs"** — good for
showing code, bad for showing how you produce it. Learners report that watching
an instructor diagnose their own mistakes is among the most valuable parts of a
workshop.

### The proposal that was made and never built

[carpentries/instructor-training#680, "The Great Slide
Issue"](https://github.com/carpentries/instructor-training/issues/680) (2018) is
the closest documented precedent to this project. `@lexnederbragt` proposed:

> Autogenerate from markdown autogenerated from the lesson material? Use
> learning objectives and key points as well as figures. Doable to code
> something up?

`@ChristinaLK` confirmed prior art existed and asked the group to justify the
*pedagogical* value before building. It was never built. The thread closed with
a shared folder of images and a short "Using slides" note. Trainers in-thread:

- `@davis68` — "I find it useful *not* to have scripted slides, but a collection
  of images I can refer to at need. This lets the discussion evolve organically
  per the local event needs."
- `@mkuzak` — "don't want to use slides (except for showing a few images)."
- `@gvwilson` — "A slide deck full of diagrams, cartoons, etc. (**but sans
  text**) would be useful."

Wilson's is the sharpest design signal in the whole search: the material worth
extracting from long-form notes is **figures, learning objectives and key
points — explicitly not prose.**

### The case for

Becker's QuorseNotes is the main advocate. The claimed benefit is that students
receive "everything from lecture, bonus content, exercises, and your speaker
notes" as a searchable chaptered site, and that a single markdown source of
truth is easier to maintain. Note two things: this is a *distribution* argument
rather than a slide-quality one, and his default profile is `slides` — he
authors slides-first and *adds* notes, which sidesteps the slideument critique
rather than answering it.

The maintenance-burden framing most sympathetic to syncing comes from
[jmablog](https://jmablog.com/post/quarto-templates/): "maintaining multiple
file formats by hand is a nuisance — you change one thing, and have to update it
in three different places", arguing for "a single source of truth — a markdown
file".

### On heading semantics

**[inferred, not found stated outright]** In a book, `#`/`##` encode
chapter/section semantics; in revealjs, `##` means one slide. The same heading
tree carries incompatible meanings across the two formats. Noted here because it
seems like it ought to be the central obstacle — but see §1, where it was tested
and turned out to be tractable.

---

## 5. Transformation: no tooling exists, and the sources say don't automate it

No R package generates slides from book chapters. The only written-down
procedure is `L06-authoring.qmd` in QuorseNotes, and it is **fully manual** —
four hand-written heuristics (keep images and diagrams; use bullet points to
summarise the text; add a lot more subheadings; separate text into manageable
chunks). Its recommended direction is slides-first. Telling detail: the
"Reverse Workflow" section (notes → slides) **trails off mid-sentence** ("You
may "). Even its author had not finished working it out.

What *is* successfully automated in the wild is **variant generation, not
condensation**:

- `blank()` in QuorseNotes — reads `Sys.getenv("QUARTO_PROFILE")` to render
  `________` on slides and the real word in the book. Fill-in-the-blank notes.
- [Nicola Rennie's worksheets](https://nrennie.rbind.io/blog/r-tutorial-worksheets-quarto/)
  — a `hide_answers` parameter plus inline R emitting `.content-hidden` fences,
  rendered twice via `quarto_render()`.
- A script in QuorseNotes extracting MCQ answers from HTML comments
  (`<!--- B --->`) to build LMS quizzes.

Every source that thought hard about prose→bullets concluded it is a human
judgment call.

---

## 6. Prior thinking in njtierney's own repositories

### ideas#142 (2019-07-29) — "use clever CSS and knitr child documents to make a slide <> post transpilation"

Proposed one source rendered twice, with `.aside[ ... ]` marking content hidden
in slide form and promoted to body text in the post. A wrapper `.Rmd` with
`output: html_document` would splice in the deck via a knitr chunk
`child = "slides.Rmd"`, differing only by stylesheet.

Two minutes after opening, the author identified the fatal flaw himself:

> I think the hardest thing is going to be parsing from the special xaringan
> `.css[]` syntax into regular text.

Correct: `.class[content]` is remark.js syntax parsed client-side, so pandoc
never produces an element for CSS to style. The next day he pivoted to YAML
rewriting and floated an output-format function, `slide_as_html_doc`.

**Status: the blocker has been removed by the platform.** Quarto's
`::: {.content-visible when-format="revealjs"}` has the same semantics as
`.aside[]` but is a standard pandoc fenced div — a real AST node any format can
act on. Superseded: knitr child documents (use `{{< include >}}` or conditional
divs), YAML rewriting (use multiple `format:` keys), and the `.aside` name
itself, which now collides with Quarto's margin-content class.

### ideas#148 (2019-08-20) — "teaching tools"

Three bullets: a lightweight MCQ quiz generator; **"Break teaching notes into
slides based on headers (essentially insert `---` before every line with any
number of `#`)"**; and a restatement of #142.

The second is the notes→slides direction and is now free — revealjs
`slide-level` splits on headings natively.

Note the asymmetry never named across the two issues: prose→slides is a regex,
slides→prose requires a parser. The easy half was filed separately from the hard
half.

### ideas#159 — MCQ quizzes

Not linked from #148 but where its first bullet is actually developed. Contains
a designed API — an in-chunk, learnr-style `quiz()` / `question()` / `answer()`
DSL — and a survey of prior art (`rmarkdown-quiz`, `questionr`, slidify's iquiz,
`rmslickquiz`, learnr#282). The most implementation-ready of the three ideas and
the easiest to lose track of.

### teachr

Not a package — a README-only idea inbox shared with Miles McBain since 2016, 33
open issues. **Contains no prior art on slides whatsoever**: zero mentions of
revealjs, xaringan, ioslides or beamer across all issues and comments. The only
"slides" hit is #32, about drawing on top of them during delivery.

Relevant issues:

- **#9 Course Design Principles** — the closest thing to a spec for what a
  scaffolded chapter should contain. "Break up lectures with exercises
  frequently" endorses one exercise per section. "Start with simple structured
  exercises and progress to open ended challenges" and "Have challenge
  components to questions that can keep the best students occupied" imply
  exercises need difficulty and extension structure, which a flat `your_turn()`
  cannot express. "Use checkpoint questions that challenge student understanding
  and give instructor feedback" implies a second, lighter exercise kind.
- **#23 creating exams and assignments** — links
  [assignr](https://github.com/r-assist/assignr), [r-exams](http://www.r-exams.org/),
  [grader](https://github.com/rstudio-education/grader). All three treat an
  exercise as a *structured object* (prompt + solution + machine-checkable
  condition). r-exams renders one definition to many formats — the closest
  structural analogue in the corpus to the book↔slides problem.
- **#4** — a decided policy on solutions, from 2016:

  > It would be ideal to put this all online, answers, exercises, etc. The value
  > of an in person course isn't having answers to exercises, but the raw access
  > to an experienced persons brain

  Solutions ship publicly. Convenient: no instructor/learner render split
  needed. But `rithmatist` currently has no representation for a solution at
  all.
- **#25** — "Make easy PDF export of all courses". Requires `type: book`, and so
  would have conflicted with the `type: website` approach in §1. Separate repos
  removes the conflict.
- **#22** — quick-start landing pages; effectively `draft_book()`'s job
  description from the other end.

---

## 7. Design conclusions

**Notes-first.** The book is the source of truth. This is the opposite of the
only shipped implementation (Becker authors slides-first), and it is chosen
deliberately: slides-first dodges the slideument problem by making the deck
primary, but the goal here is a book that stands alone as a reference.

**Slides live in a separate repository.** This removes the book/revealjs
incompatibility entirely (§1), lets the book stay `type: book` with full PDF
support (teachr #25), and prevents the render-order destruction and profile
merge crashes. The cost: no shared include fragments, since the repos cannot
reach into each other. Sync therefore means *structure plus a staleness check
across repositories*, not shared source.

**Generate structure, not prose.** Converging on Wilson's "sans text" and
Nederbragt's "learning objectives and key points as well as figures": headings,
figures, code chunks and exercise stubs have stable identity across both
formats. Paragraphs do not. The package should scaffold a deck whose *skeleton*
matches the chapter and leave the slide text to be written.

**Staleness detection over regeneration.** Store a hash of the source chapter in
the generated deck; report which decks have drifted from their chapter rather
than silently regenerating. Deterministic, fast, free, and reviewable.

**LLM summarisation is deferred, not adopted.** The prose→bullets condensation
is precisely the step §4 and §5 argue should stay human. If revisited, it should
be an explicitly-invoked, review-before-accept, one-shot draft — never in the
render path, since an LLM step is not invertible and a regex is. Recorded as an
open question, not a planned feature.

**Exercises stay as callouts.** Resolved 2026-07-21. The argument for structured
exercise objects (teachr #23, #13) was that only they can be *rendered
differently* per target — full prompt in the book, terse prompt on the slide.
That argument dissolved once slides became structure-only with hand-written
text: if the slide's exercise text is written by hand anyway, per-target
rendering buys nothing.

Machine-readable difficulty (teachr #9) was considered and deferred: no concrete
consumer exists for the metadata yet, and an attribute every exercise must carry
is a real cost paid against a speculative benefit. Nothing is foreclosed — a
Quarto callout can carry attributes without becoming an R object:

```markdown
::: {.callout-note title="Your Turn" difficulty="simple" minutes="5"}
```

so difficulty can be added later, additively, with existing exercises remaining
valid. Revisit when something would actually consume it. Candidates considered:
per-chapter timing estimates checked against the Overview duration, a
course-wide difficulty gradient report, and filtering exercises into variant
outputs.

**Quizzes are solved upstream; do not implement.** ideas#159 (2019) designed a
learnr-style `quiz()` / `question()` / `answer()` DSL because nothing suitable
existed. That is no longer true:

- [webexercises](https://github.com/PsyTeachR/webexercises) (CRAN) — MCQ,
  fill-in-blanks and hidden solutions as **static HTML with no server**. Closest
  fit for a Quarto book.
- [quarto-live](https://github.com/r-wasm/quarto-live) (r-wasm) — WebAssembly
  runnable and checkable exercises for R and Python in Quarto, no server.
- [learnr](https://cran.r-project.org/package=learnr) (CRAN) — the original
  `quiz()` API, but requires a Shiny runtime and so does not suit a static book.
- [exams](http://www.r-exams.org/) (CRAN) — one definition, many formats;
  heavyweight and exam-oriented.

At most, scaffold *into* `webexercises` or `quarto-live` syntax.

**Exercises stay in their own repository, not folded into the book.** Existing
practice (e.g. [qmd4sci-exercises](https://github.com/njtierney/qmd4sci-exercises))
ships numbered exercise directories — `exercises/01-qmd-example`,
`02-qmd-figures-chunks` — delivered to students via `usethis::use_course()`.
That is a *working environment*: a local project with data and editable files. A
book chapter cannot be one. The book states the task and points at the exercise
directory; the exercises repo holds the files. Same "link, don't sync" pattern
as §3.

**Consequence: the spine spans three repositories, not two.** Book, slides and
exercises all share one numbered chapter spine. The package's job is therefore
better described as *maintaining a consistent chapter spine across several
repositories* than as scaffolding a book — which is why the original name
`coursebookr` was wrong in concept, not merely in scope.

---

## References

**Quarto documentation**
- Conditional content — https://quarto.org/docs/authoring/conditional.html
- Includes — https://quarto.org/docs/authoring/includes.html

**Quarto issue threads**
- #1433, book projects and revealjs — https://github.com/quarto-dev/quarto-cli/discussions/1433
- #3194, profiles — https://github.com/quarto-dev/quarto-cli/discussions/3194
- #3215, `when-format` and revealjs — https://github.com/quarto-dev/quarto-cli/discussions/3215

**Pedagogy**
- Fowler, "Slideument" — https://martinfowler.com/bliki/Slideument.html
- Carpentries instructor notes — https://carpentries.github.io/instructor-training/instructor/instructor-notes.html
- "The Great Slide Issue" — https://github.com/carpentries/instructor-training/issues/680

**Implementations and templates**
- QuorseNotes — https://github.com/db7-coursenotes/QuorseNotes
- Becker, ECOTS 2024 — https://www.causeweb.org/cause/ecots/ecots24/program/workshops/becker
- quarto_book_slides_template — https://github.com/ruboerner/quarto_book_slides_template
- rdm-quarto-workshop-template — https://github.com/UtrechtUniversity/rdm-quarto-workshop-template
- babelquarto — https://github.com/ropensci-review-tools/babelquarto

**Course repositories**
- Heiss — https://github.com/andrewheiss/evalsp25.classes.andrewheiss.com
- datascience-box — https://github.com/rstudio-education/datascience-box
- stat545 — https://github.com/rstudio-education/stat545
- welcome-to-the-tidyverse — https://github.com/rstudio-education/welcome-to-the-tidyverse
- Tanaka — https://github.com/emitanaka/workshop-intro-stats
- Carpentries workbench template — https://github.com/carpentries/workbench-template-rmd

**Blog posts**
- jmablog on Quarto templates — https://jmablog.com/post/quarto-templates/
- Rennie on tutorial worksheets — https://nrennie.rbind.io/blog/r-tutorial-worksheets-quarto/
- Tackett, teaching with Quarto (JSM 2023) — https://maria.quarto.pub/teach-with-quarto-jsm/

**Exercise tooling**
- assignr — https://github.com/r-assist/assignr
- r-exams — http://www.r-exams.org/
- grader — https://github.com/rstudio-education/grader

**Own repositories** (private)
- njtierney/ideas#142, #148, #159
- njtierney/teachr#2, #4, #9, #13, #22, #23, #25
