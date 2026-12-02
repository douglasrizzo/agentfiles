# Review documentation

Check that the documentation the diff adds or changes is true: of the code, of the tests, of the
sources it cites, and of the project's rules for documents. A document can build cleanly and read
well while stating a default the code does not have, a guarantee the code does not enforce, or an
agreement the tests mark as a known failure. Every finding names the claim and the evidence that
contradicts it; read the code, test or source before reporting, never infer.

## What counts as documentation

Pages (Markdown, reST, MyST), the README and CONTRIBUTING, architecture decision records,
planning documents, notebook prose, and the prose of docstrings and comments where it describes
behaviour beyond the call signature. A docstring's parameter list against its signature belongs to
the Python checklist, not here.

## Read first

Unless they are already in your context: the project's instruction files (`AGENTS.md`,
`CLAUDE.md`, `CONTRIBUTING.md`) and any documentation charter they point to, such as a docs
`AGENTS.md`, a style guide or a citation convention. Note where the project keeps its sources: a
bibliography file, local copies or text extracts of the papers it cites, a reference
implementation's source.

## Checks

1. **Claims against the code** — for every default, behaviour, error condition, guarantee, limit
   and API name the changed text states, find the code that implements it and compare. Flag a
   default that differs from the signature, a guarantee the code does not enforce or that holds
   only on some inputs (an estimate "within the bounds" that is NaN for an empty row), an error
   the code never raises, a range stated looser or tighter than the check (`between 0 and 1` for
   a check of `0 < x < 1`), and a name that does not exist at the path given.

2. **Claims against the tests** — for every statement about what the tests check, how closely
   results agree with a reference implementation, or a measured number: find the test and compare
   its tolerance, its cases and its expected failures (`xfail`, `skip`, departure lists). A claim
   of agreement over cases that a test marks as a known failure is a finding, and so is a
   tolerance quoted tighter than the one the test asserts.

3. **Citations against sources** — where the project cites sources and keeps readable copies:
   each quotation appears at the cited location, each page, equation, table or theorem says what
   the text attributes to it, and each new bibliography entry has the fields the project's
   convention requires. Check every new or changed citation you can reach; list the ones you could
   not check and why (no local copy, an image-only scan). Follow the project's own rule for page
   numbers, such as printed pages against PDF pages.

4. **Moved or rewritten text** — when text moves between files (docstrings to pages, one page to
   another) or is rewritten in another markup, compare the old text, from `git show <base>:<path>`,
   with the new: every formula, citation location, number and source reference arrives intact,
   attached to the same source, with its meaning unchanged, and the old location's remaining
   references point to the new one.

5. **One fact, one value** — a default, number, name or rule stated in several documents (a
   docstring, a page, a decision record, the README, a planning document) agrees everywhere. Flag
   each copy that disagrees, and, where the project gives each topic one home, a copy that should
   be a link.

6. **The project's documentation rules** — each written rule the changed text can break: voice
   and tense, history words, audience, length budgets, required sections, where a topic lives, which
   names or packages may appear where. Quote the rule and its file; no inferences from a
   document's spirit.

7. **Examples** — code blocks and commands that no test runs: every name exists in the current
   API, arguments match the signatures, imports use the paths the project prescribes, and output
   shown is what the code returns. Run an example when it is quick and touches nothing outside a
   scratch directory.

8. **Links and rendering** — internal links and cross-references resolve, and markup survives the
   build: no role, directive or math left as literal text, no table that collapses. When the project
   documents a docs build command, run it with the project's strictness and report its warnings.

Order findings by harm: a claim that would make a reader misuse the code or misreport a result
(checks 1, 2 and 4) first, then sources (3), then consistency, rules, examples and rendering.
Group findings that share one cause, such as one default misstated in three files, into a single
finding that lists every location.

## Output format

```
## Documentation Issues

### <file>:<line> — <high|medium|low> — <short title>
- **Claim**: <what the text says>
- **Evidence**: <the code, test, source location or quoted rule that contradicts it, with file:line or page>
- **Fix**: <the corrected statement, or the change to make>
```

End with the documents and the kinds of claims you checked and found correct, and the citations
you could not check, so the reader knows what the review covered.

If no issues found: `## Documentation Issues\n\nNo issues found.`, followed by what was checked.
