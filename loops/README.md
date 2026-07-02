# loops

How I run AI agents for days (or overnight) to ship real features while I sleep, without
burning a fortune in tokens. This is the setup I used to build real-time collaboration in
[Wireflow](https://wireflow.ai).

Two parts: the loop itself (credit to Andrej Karpathy), and the cost trick (Fable plans,
cheaper agents execute).

---

## Part 1: the loop

The core idea comes from Karpathy's field notes on long-running agents. You stop hand-holding
one prompt at a time and instead give the model a loop it can run on its own. The rules that
actually matter:

1. **Write the loop, not the prompt.** A prompt is one message. A loop is a procedure the
   model repeats until the work is done: pick up the task, do it, verify against a rubric,
   commit, move to the next thing.
2. **Write to disk, not to context.** The context window lies and compacts. A file on disk
   doesn't. Keep a running state file (`progress.md`, `tasks.json`) the agent updates every
   step, so any restart picks up exactly where it left off.
3. **Separate the roles.** One agent plans and writes the spec. A different agent does the
   work and never sees the grading. A third checks the output against the contract. Mixing
   plan, build, and judge into one agent is the fastest road to slop.
4. **Negotiate the contract first.** Before any code gets written, the planner writes down
   what "done" looks like as a checklist of testable assertions. That single file is what
   gets graded. This is the change that moved my runs from noise to shipped work.
5. **Let it restart.** If the run gets wrong, don't nurse it back. Reset to the last good
   state on disk and start the loop clean. Cheaper and cleaner than untangling a confused run.

The bottleneck always moves. When planning is solved, verifying becomes the bottleneck.
When verifying is automated, taste becomes the bottleneck. Find the new one, ship a smaller
loop, repeat.

## Part 2: the cost trick

A frontier model grinding for hours or days eats tokens fast. Fable 5 is the most capable
coding model right now, but at $10 per million in and $50 per million out, you do not want it
writing every line for two days straight.

So split the work by cost:

- **Fable plans and reviews.** It holds the contract, decides what to build next, and judges
  the output. High-value, low-volume thinking.
- **Cheaper agents execute.** Fable spawns Opus (or smaller) sub-agents to do the heavy
  lifting, each with a tight, scoped context. They write the code, run the tests, report back.
- **Guide, don't redo.** Fable reads their results, corrects course, and spawns the next batch.
  It never re-does the grunt work itself.

Because the sub-agents run on small focused contexts instead of one giant ballooning one, you
get days of autonomous work at a fraction of the tokens a single top-model run would cost.

## The short version

Give the model a loop, not a prompt. Keep state on disk. Split plan / build / judge across
different agents. Let the expensive model plan and grade, let cheaper agents do the work.
Restart clean when it drifts.

---

Credit: the loop principles are adapted from Andrej Karpathy's notes on long-running agents.
The cost split is what I run day to day shipping [Wireflow](https://wireflow.ai). Questions?
I'm [@michaelaubry](https://www.instagram.com/michaelaubry).
