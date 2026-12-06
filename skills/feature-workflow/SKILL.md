---
name: feature-workflow
description: Phase-wise workflow for implementing a new feature or user story from a Feature.md file. Use whenever the user asks to implement, build, design, or plan a new feature or story, or mentions Feature.md, PLAN.md, Tracking.md, or "phase wise implementation". Reviews existing code with graphify first, writes a lean phased plan, implements one phase at a time with a review gate after each, and finishes with plain-language documentation.
---

# Feature Workflow

Follow this workflow every time a new feature is implemented. Do not skip steps or merge phases.

## Ground rules

- **Never guess.** If a requirement, behaviour, or constraint is unclear, stop and ask the user. Batch questions together and ask them before writing the plan or the code that depends on them.
- **Build only what Feature.md needs.** No nice-to-haves, speculative abstractions, or future-proofing.
- **One phase at a time.** Never start the next phase without explicit approval.
- Reuse what already exists. Follow the repo's existing patterns, naming, and conventions.

## Step 1: Understand the feature

1. Read `Feature.md` fully. Ask the user for its location if it is not in the repo root.
2. Summarise the goal, scope, and acceptance criteria in a few lines.
3. List open questions and ambiguities. Ask the user about them now.

## Step 2: Review what already exists

Use **graphify** to explore the codebase before planning. Fall back to normal search (`rg`, file reads) only if graphify is unavailable or insufficient.

Find out:
- Which parts of the feature are already implemented, fully or partly
- Existing modules, components, APIs, data models, and utilities that can be reused
- Where the new code should live, and what it touches

Plan only the remaining work. Note what exists and what is being reused at the top of `PLAN.md`.

## Step 3: Write PLAN.md

Create `PLAN.md` with:

1. **Overview**: the feature in 2-3 sentences
2. **Already implemented / reusable**: findings from Step 2
3. **Design**: approach, key decisions, and why. Use Mermaid diagrams where they help (architecture, data flow, sequence, state, ER). Skip diagrams that add nothing.
4. **Phases**: each phase is small, independently reviewable, and leaves the code working. For each phase:
   - Goal
   - Tasks (files and components to add or change)
   - How it will be verified (tests or manual checks)
   - Done criteria
5. **Out of scope**: things deliberately not being built
6. **Open questions**: anything still unresolved

### Self-critique before finalising

Review the draft plan and ask of every task, abstraction, and layer:
- Does Feature.md actually require this?
- Is there a simpler way using what already exists?
- Is this an interface, config option, or abstraction with only one use?
- Is this a nice-to-have?

Remove or defer anything that fails. Record removed items under "Out of scope". Present the plan to the user and **wait for approval before implementing**.

## Step 4: Create Tracking.md

Create `Tracking.md` with a section per phase containing a checklist of tasks, a status (`Not started`, `In progress`, `In review`, `Approved`), and notes on decisions, deviations, or review feedback. Update it as work progresses, not just at the end.

## Step 5: Implement one phase

1. Set the phase to `In progress` in `Tracking.md`.
2. Implement only the tasks in that phase. Reuse existing code. Keep changes minimal.
3. Run the verification defined in the plan (tests, lint, type checks, build) and fix failures.
4. Self-critique the diff: remove unused code, speculative abstractions, and anything beyond the phase scope.
5. Tick off completed tasks and set the status to `In review` in `Tracking.md`.

## Step 6: Review gate (mandatory)

Stop and present to the user:
- What was implemented, with the files changed
- Verification results
- Deviations from the plan and why
- Any questions that came up

Then **wait**.

- **Approved**: mark the phase `Approved` and start the next phase at Step 5.
- **Changes requested**: update the implementation per the comments, record the feedback in `Tracking.md`, re-verify, and return to this gate. Do not move on until approved.
- If feedback changes the design, update `PLAN.md` too and tell the user.

## Step 7: Document the feature

After the final phase is approved, write feature documentation in `docs/<feature-name>.md`. Use the repo's existing docs location if it has one. Write in plain, simple language for a new developer, a tester, and an operator. No unexplained jargon. Include:

- **What it does**: a short description of the feature and the problem it solves
- **How it works**: a simple explanation of the flow, with a diagram if useful
- **Where the code lives**: key files and modules
- **Configuration**: settings, environment variables, and feature flags, if any
- **How to test it**: scenarios, edge cases, and expected results
- **How to operate it**: logs, monitoring, common failures, and how to troubleshoot them
- **Known limitations** and anything deliberately left out of scope

Ask the user to review the docs, then mark the feature complete in `Tracking.md`.
