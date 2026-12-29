---
name: update-info
description: Updates the information the job search relies on, which is the user's profile facts, job sites (sources.md), scoring criteria (scoring.md) and, when they are affected, the base CVs. Use when the user wants to add, correct or remove experience, skills, contact details, availability, preferences, job sites or scoring weights.
argument-hint: <what to change>
---

# Update profile, sources or scoring

Input: $ARGUMENTS

If the input does not say what to change, ask. To add a new job profile, use `/setup`. The rules in `CLAUDE.md` apply.

## 1. Find what is affected
| Change | File in `Profiles/<profile>/` |
|---|---|
| Experience, projects, skills, languages, certificates, contact details, availability | `profile.md`, and perhaps `cv.tex` |
| Places to search | `sources.md` |
| Deal-breakers, target roles, weights | `scoring.md` |

Read the files before proposing anything. Facts such as contact details, languages and education
appear in several profiles, so check them all. If a preference appears in `profile.md` and in
`scoring.md`, keep them consistent.

## 2. Prepare the change
- **Facts:** write only what the user said. Ask for missing details, such as dates, instead of
  guessing them. If the new fact contradicts an existing one, show both and ask.
- **Job sites:** check that the site is not already listed and that its link opens. Then check
  its terms and `robots.txt`, and whether its offers can be read. Propose a status and notes
  based on the result. If it could not be tested, use the status `new`.
- **Scoring:** the weights must add up to 100%. If one changes, propose how to adjust the others.
- **CV:** if the change matters for the CV, propose the exact text as a separate change. If it
  needs space, say what would be shortened or removed, because the CV must fit on 1 page.

Never put personal data in `templates/`.

## 3. Ask
Show each file with its current and new text, and wait for the user's confirmation. Apply only
what they approve.

## 4. Apply and check
1. Edit the approved files and nothing else.
2. If `cv.tex` changed, compile it twice with LuaLaTeX from its own folder, with the build files
   in a temporary folder outside the project. Check the PDF visually as `CLAUDE.md` requires,
   then replace `cv.pdf`. If the result is not exactly 1 page, propose what to cut.
3. Stage only the files that changed, summarise them and propose a commit message. Never commit
   or push.

If tailored CVs or offers already in the tracker may be affected, mention it. Do not change them.
