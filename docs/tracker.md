# Notion tracker

The skills store the offers in a Notion database called **Job Tracker**. `/setup` can create it.
To create it by hand, use these exact names, because the skills look for them.

| Field | Type | Content |
|---|---|---|
| `Offer` | Title | Job title |
| `Status` | Status | See below. Default: `New` |
| `Profile` | Select | One option for each `Tracker name` in `settings.md` |
| `Score` | Number | From 0 to 100 |
| `Company` | Text | |
| `Location` | Text | |
| `Salary` | Text | As stated in the offer, or "not stated" |
| `Accommodation` | Select | `Included`, `Optional or paid`, `Help finding it`, `Not offered`, `Not stated`. Only for profiles where it matters |
| `Link` | URL | |
| `Source` | Text | Site from `sources.md` where the offer was found |
| `Contact` | Text | Professional and public contact details only |
| `Found on` | Date | |
| `Last checked` | Date | Last time the link was opened and the offer was still available |
| `Start date` | Date | |
| `Deadline` | Date | |
| `Applied on` | Date | |
| `Notes` | Text | Ratings, warnings, questions and replies |

## View
The search reads the whole tracker through a table view called **Default view**. It must not have
filters: the search cannot see the rows that it hides, and would add those offers again. To filter the
offers, create other views.

## Status
| Group | Options |
|---|---|
| To do | `New` |
| In progress | `Apply`, `Ready to send`, `Applied`, `Interview` |
| Complete | `Accepted`, `Rejected`, `Discarded`, `Expired` |

New offers arrive as `New`. The user sets `Apply` or `Discarded` to decide. Keep the discarded
offers: they stop the search from reviewing them again.
