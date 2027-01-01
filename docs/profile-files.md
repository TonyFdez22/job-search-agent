# Profile files

Each kind of job has its own folder, `Profiles/<profile>/`. `/setup` creates it with these files:

| File | Content |
|---|---|
| `profile.md` | The user's facts, from `Profiles/_template/profile.md` |
| `scoring.md` | Criteria to discard and rate offers |
| `sources.md` | Job sites to search |
| `cv.tex` and `cv.pdf` | Base CV, from one of the `templates/` |

The skills depend on the headings and tables below, so keep their names.

# Format of `scoring.md`

The criteria and weights are an example: agree them with the user. The weights must add up to 100%.
"Minimum fit" is optional: without it, offers that fit badly are kept with a low score. Someone who is
changing careers may prefer a lower minimum.

```markdown
# Scoring: <kind of job>

Used to rank the offers found in `sources.md`.

## Target roles
- The roles and places in "Search preferences" of `profile.md`.

## Deal-breakers
Discard the offer, and say why, if any of these applies:
- It is clearly above the user's level in `profile.md`.
- The user cannot work there, because of the place, the work permit or where the company hires.
- It requires a language the user does not speak.
- It requires a qualification or certificate that the user does not have, and the user does not meet
  any alternative that it accepts. If it is a short course that the user can take before starting, do
  not discard it: mention it.
- The stated pay is clearly below the minimum in `profile.md`, if there is one.

If the offer does not state one of these details, do not discard it: mark it as "not stated" and
tell the user to ask.

## Score
Rate each criterion from 0 to 100 and add them up using the weights.

| Criterion | Weight | What to look at |
|---|---|---|
| Chances of being hired | 45% | How well the user's real experience fits the requirements |
| Role | 25% | How close the daily work is to the target roles |
| Salary | 20% | Pay compared with the cost of living where the job is based |
| Offer reliability | 10% | Recent date, clear details, official source, no placement fees |

## Minimum fit
Discard the offer, whatever its total, if the chances of being hired are below 30.

## Missing information
Never guess a missing figure. If the salary is not published, rate it 50, show "not stated" next to
it and list it as a question for the employer.
```

# Format of `sources.md`

````markdown
# Search sources: <kind of job>

Every search for this profile reads this file first and uses the sites listed here. To add a
site, add a row with its name and URL and set the status to `new`. The next search will
include it.

## Status values
- `new`: just added. The next search checks its access rules, tries it and proposes a
  status.
- `active`: searched automatically.
- `manual`: blocks automated access or needs a login. Not searched; the link is given to the
  user to open.
- `paused`: not searched for now. The notes give the reason and whether to retry.

## Sites
| Name | URL | Status | Last checked | Notes |
|---|---|---|---|---|
| LinkedIn | https://www.linkedin.com/jobs/ | manual | | Automated access not allowed |
````

## Optional section: "Pages to read"
Without it, the search opens each site directly. With it, `list-offers.pl` always reads the same
pages. Add it once the sites have been tested, with a row for **every** `active` site.

````markdown
## Pages to read
The exact pages that `.claude/skills/find-jobs/list-offers.pl` reads for each `active` site. To add
or fix a page, change this table, not the code.

- `Page`: `{a,b}` stands for one address with `a` and another with `b`. `{0+20}` is a counter that
  starts at 0 and adds 20 on each page, until a page adds no offers.
- `Offer links`: regular expression that only the links to offers match. It cannot contain the
  vertical bar, which separates the columns.
- `Max pages`: how many pages of each list to follow. Without a counter, they are `?page=2`,
  `?page=3`...
- `Wait`: seconds between requests. Follow the `robots.txt` of the site.
- `Text when empty`: what the page says when it has no offers. Without it, a site with no offers
  counts as failed.
- `Known limit`: what the site never shows to automated requests. The coverage summary repeats it.

| Site | Page | Offer links | Max pages | Wait | Text when empty | Known limit |
|---|---|---|---|---|---|---|
| Example Jobs | https://jobs.example.com/{design,programming}?page={1+1} | `^/jobs/\d+$` | 5 | 3 | no open positions | |
````
