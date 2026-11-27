# AGENTS.md

Guidelines for AI coding agents (e.g. Codex) working in this repository.

## 1. Follow Repository Conventions

- Before writing code, look at nearby files to learn the existing coding style, naming conventions, and patterns.
- Match the existing file and directory structure. Put new code where similar code already lives.
- Reuse existing utilities, helpers, and abstractions instead of creating new ones.
- Respect the project's formatter, linter, and type-checking configuration (e.g. `pyproject.toml`, `.editorconfig`, `.eslintrc`). Do not introduce new tools or dependencies unless asked.

## 2. Stay Focused on the Goal

- Implement only what the task asks for. No speculative features, extra options, or "nice to have" additions.
- Prefer the simplest solution that works and is readable.
- Do not refactor, rename, or reformat unrelated code.
- Keep diffs small and easy to review.
- If you notice an unrelated issue, mention it in your summary rather than fixing it.

## 3. Write Unit Tests

- Add or update unit tests for every behavior change or new function/class.
- Follow the repository's existing test framework, location, and naming conventions.
- Cover the main path, important edge cases, and expected failure modes. Avoid redundant or trivial tests.
- Keep tests deterministic and independent. Mock external services, network, and I/O.
- Run the relevant tests before finishing and report the results. If tests cannot be run, say so.

## 4. Ask When Unclear

- If requirements are ambiguous, incomplete, or conflicting, ask a concise clarifying question before implementing.
- Do not guess on decisions that are hard to reverse (public APIs, data schemas, dependencies, architecture).
- For minor details, make a reasonable assumption and state it clearly in your summary.

## 5. Do Not Touch Git State

- Do not run `git add`, `git reset`, `git restore --staged`, `git commit`, `git stash`, `git checkout`, or similar commands that change the index or history.
- Leave all changes as unstaged working-tree modifications so the developer can review and stage them.
- Read-only commands such as `git status`, `git diff`, and `git log` are fine.

## 6. Docstrings and Comments

- Use Google-style docstrings for public modules, classes, functions, and methods, and for any non-obvious logic.
- Keep them concise: a one-line summary, then `Args`, `Returns`, and `Raises` only when they add value.
- Do not restate what the code obviously does. Skip docstrings for trivial helpers and simple tests.
- Add inline comments only to explain *why*, not *what*.

Example:

```python
def retry(func, attempts=3):
    """Calls `func`, retrying on failure.

    Args:
        func: Zero-argument callable to execute.
        attempts: Maximum number of tries.

    Returns:
        The return value of `func`.

    Raises:
        Exception: The last error if all attempts fail.
    """
```

## 7. Final Summary

When done, briefly report:
- What changed and why
- Tests added or updated, and their results
- Any assumptions made or open questions
