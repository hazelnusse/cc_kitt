# Plan: AI Hero courses on cc_kitt (formerly cpp_template)

*Written 2026-12-25, revised the same day once the paid course was identified.
Budget: 1–2 hours per day.*

## The courses

### AI Coding Crash Course (paid)

<https://www.aihero.dev/workshops/ai-coding-crash-course>

- **Size:** "nearly 60 lessons" in 6 sections. The page suggests "about 3 days" or
  "a couple of hours a day over the course of a week or so", so **about 1–2 weeks**
  at 1–2 h/day.
- **Format:** self-paced. Each lesson has a video, a written guide with commands
  and prompts, and a quiz. Progress is tracked on the site. You work "in your own
  codebase" and build "several real features end-to-end". No starter repo or
  language is mentioned, so a C++/Bazel repo is fine.
- **Tools:** Claude Code is the main harness (Codex is mentioned as an
  alternative). Skills are markdown files that any Claude-compatible agent can
  read.
- **Topics listed** (the section and lesson titles didn't load on the page, so
  this is the advertised topic list, not the table of contents):
  - Smart zone / dumb zone
  - Managing context
  - Compaction vs. handoff
  - Grilling
  - Codebase exploration
  - AGENTS.md
  - Skills
  - Progressive disclosure
  - Crystal clear requirements
  - Decomposing complex work into session-sized chunks
  - Handoffs
  - Subagents
- **Not on the page:** PRDs, TDD and Ralph. Those appear in Matt's skills repo and
  in his separate cohort course ("Claude Code for Real Engineers"), not in this
  course's description.

### Free 7-part skills email course

Signed up via `aihero.dev/skills/subscribe`. That page returned 404 on 2026-12-25,
so its contents weren't verified. It most likely walks through Matt Pocock's
open-source skills (<https://github.com/mattpocock/skills>), which are already
installed here as the `mattpocock-skills` plugin: `grilling`, `tdd`, `prototype`,
`research`, `domain-modeling`, `codebase-design`, `code-review`, `pr`,
`writing-for-agents`, ... This is probably where TDD comes from, since the crash
course doesn't list it.

## Why cc_kitt, but scoped down

The original Aug 2026 plan (fragments in `docs/archive/`) is mostly
infrastructure: many compilers and platforms, bare-metal QEMU, MC/DC coverage,
CMake/Meson shims for consumers, gh-pages docs. That is a poor first exercise for
agent workflows, because feedback is slow, "done" is fuzzy, and agents struggle
with toolchain debugging.

The course has you build "real features end-to-end", and agent workflows work
best with fast, pass/fail tests. The plan already contains the ideal piece for
that: **the in-house, macro-free test framework**. It is pure C++,
self-contained, very testable, and wanted anyway.

> **v0.1 scope:** a hermetic clang toolchain + `bazel test //...` passing on
> Linux, with the in-house test framework built test-first.
> Everything else waits: more compilers, embedded targets, sanitizers, MC/DC,
> consumer shims, docs.

Design constraint for the framework (from `bare-metal-single-toolchain.md`): it
should work **without exceptions, and ideally without the heap**, so it can run on
bare-metal targets later.

## Already done (before starting the course)

- Baseline commit with the Nix-pinned bazelisk wrapper (`2ca92ce`).
- Hermetic clang (hermetic-llvm) + `//tests:smoke_test` passing (`0563b7d`).

So the course can start on real feature work instead of toolchain setup.

## Schedule

Work through the crash course in order, about 30–45 min of lessons per session
and the rest applying them to cc_kitt. Read the free emails on the same days,
as a supplement. Phases follow the advertised topics; adjust them once the actual
6 sections are visible.

| Phase | Course topics | What to do on cc_kitt |
|---|---|---|
| 1. Context basics | Smart zone / dumb zone, managing context, compaction vs. handoff | Small tasks to practise the loop: e.g. a `tests/` README, or a second trivial test. Watch how context use grows, and practise clearing vs. compacting. |
| 2. Exploration and steering | Codebase exploration, AGENTS.md, skills, progressive disclosure | Write a short CLAUDE.md/AGENTS.md: how to build and test (`bazelisk test //...`, always through `tools/bazel`), "no buildFHSEnv", "add Nix packages only when needed". Point to `docs/notes/` for deeper context rather than inlining it (progressive disclosure). The `writing-for-agents` skill helps. |
| 3. Requirements | Grilling, crystal clear requirements | Use `/grill-me` (`grilling` skill) to cut the old plan down to v0.1 and pin down the test framework's requirements: registration, assertions, reporting, exit codes, no exceptions/heap. Write them into the repo. |
| 4. Decomposition | Decomposing complex work into session-sized chunks, handoffs | Break the framework into session-sized issues. End sessions with a handoff note in the repo so the next one starts clean. |
| 5. Building features | Subagents, plus TDD from the email course (`/tdd`) | Build the framework one chunk per session, test-first. Solve bootstrapping first: a tiny plain-`main` test runner, or self-tests once the basics work. Use subagents for side research (e.g. "how does `std::source_location` behave in clang 23?"). Review with `/code-review`. |
| 6. Next phase | (wrap-up) | Use `/research` or `/prototype` to pick the next item from the original plan (a second compiler, the CMake consumer shim, a bare-metal target; see `docs/notes/`), then grill it into new requirements. |

After that, the rest of the original plan becomes a backlog fed through the same
loop, one piece at a time, instead of being designed all up front.

## Practical tips

- `.bazeliskrc` uses `USE_BAZEL_VERSION=rolling`. If a Bazel update breaks the
  build mid-lesson, either regenerate (`bazel mod deps --lockfile_mode=update`,
  `bazel run //tools:preset.update`) or pin a version until the course is done.
- Claude Code deletes transcripts and plan files older than 30 days by default
  (`cleanupPeriodDays`). That is how the original plan was lost. Keep
  requirements, plans and handoff notes in the repo, or raise the setting.
