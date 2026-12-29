# job-search-agent

A personal job search agent for [Claude Code](https://claude.com/claude-code). It finds job offers,
scores them against your profile, tailors your CV to each one and keeps track of your
applications. It never applies or writes to companies for you: you always send everything.

It works for any kind of job. `/setup` creates a profile for each one you are looking for, with your
facts, job sites and criteria.

> **Keep your copy private.** After the setup, it contains your CV, contact details and
> applications. Never push it to a public repository.

## What it does
| Command | Use |
|---|---|
| `/setup` | Prepares the agent for you. Start here |
| `/find-jobs [profile]` | Searches the job sites, checks each offer and scores it |
| `/check-cv <offer>` | Compares your CV with an offer |
| `/prepare-application <offer>` | Writes a tailored 1-page CV, the message and the form answers |
| `/check-replies [company]` | Looks for replies in Gmail and updates the tracker |
| `/update-info <change>` | Updates your facts, job sites or scoring |

Two optional [scheduled tasks](docs/scheduled-tasks.md) search every day and check for replies.

## Requirements
| Tool | Needed for |
|---|---|
| Claude Code, with a Claude account | Everything |
| LuaLaTeX, from [MiKTeX](https://miktex.org/) or [TeX Live](https://tug.org/texlive/) | Creating the CVs |
| `pdftotext`, from [Poppler](https://poppler.freedesktop.org/) | Checking that the CVs can be read by recruitment software |
| Bash, Perl and `curl` | Reading the job sites. On Windows, [Git for Windows](https://gitforwindows.org/) includes them |
| Notion connected to Claude | The tracker |
| Gmail connected to Claude | Reply checks and summary emails (optional) |

## Install
1. Make a **private** copy. On GitHub, choose **Use this template > Create a new repository** and
   select **Private**. Do not fork it: forks of a public repository are public.

   If that button is not available, download the ZIP and start a new private repository with it.
2. Clone your copy and open its folder in Claude Code.
3. Run `/setup`, or `/setup <path to your current CV>`. It asks for what it needs and shows you
   everything before saving it.
4. Review the changes, commit them and push them to your private repository.
5. Run `/find-jobs`.

## How it is organised
| Path | Content |
|---|---|
| `settings.md` | Language, time zone and profiles in use |
| `Profiles/_template/` | Empty `profile.md` that `/setup` copies |
| `Profiles/<profile>/` | Created by `/setup`: your facts (`profile.md`), job sites (`sources.md`), criteria (`scoring.md`) and base CV |
| `applications/` | One folder for each application |
| `templates/` | CV templates without personal data |
| `docs/` | Format of the [profile files](docs/profile-files.md), the [tracker](docs/tracker.md) and the [scheduled tasks](docs/scheduled-tasks.md) |
| `CLAUDE.md` | The rules that the agent follows |

## Good to know
- The agent only uses facts from your profile. Check every CV and message before sending it.
- It respects the terms and `robots.txt` of each site, and does not automate LinkedIn. Sites change:
  the status and dates in `sources.md` show when each one was last checked. Some sites allow
  personal use only.
- What the agent reads, including your profile and the emails it opens, is processed by Claude.
  Offers are saved in your own Notion.

## License
[MIT](LICENSE). Parts of `check-cv` and `check-replies` are adapted from
[ai-job-search](https://github.com/MadsLorentzen/ai-job-search), also under the
[MIT license](.claude/skills/check-cv/LICENSE-ai-job-search).
