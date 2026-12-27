# Cost series and eventing safety

Code, logs and charts behind the cost series and the eventing safety posts on [datadrivendressage](https://datadrivendressage.substack.com). This used to be called the MER series, Parts 4-8, and the code still uses those part numbers. The other posts are in [datadrivendressage-analysis](https://github.com/datadrivendressage/datadrivendressage-analysis).

| Part | Post | Section of the do-file |
|---|---|---|
| 4-5 | [The Eventing MER: Part 1--What happened to participation and move-ups?](https://datadrivendressage.substack.com/p/the-eventing-mer-part-1-what-happened)<br>[The Eventing MER: Part 2--Did Eventing Get Safer?](https://datadrivendressage.substack.com/p/the-eventing-mer-part-2-did-eventing) | PART 4-5 |
| 6-7 | [Follow the Money: Part 1--Does USDF Make Money?](https://datadrivendressage.substack.com/p/follow-the-money-part-1-does-usdf)<br>[Follow the Money: Part 2--Does USEF Make Money?](https://datadrivendressage.substack.com/p/follow-the-money-part-2-does-usef) | PART 6-7 |
| 8 | [Follow the Money: Part 3--How Big a Hit Could the MER Be?](https://datadrivendressage.substack.com/p/follow-the-money-part-3-how-big-a) | PART 8 |

Files:
- `mer_parts4_8_public.do`: the Stata code for all five posts, one PART per post
- `mer_parts4_8_public.log`: the latest output (second update, December 23, 2026)
- `mer_parts4_8_public_update1.log`: the output from the first update (December 19, 2026)
- `mer_parts4_8_public_original.log`: the original output (December 18, 2026)
- `figures/`: the charts in the posts

Data: public tax filings (Form 990) for USEF, USDF, USEA, USHJA and the Arabian Horse Association; published member, competition and eventing statistics; USEA's public results pages; and publicly posted results from select recognized dressage shows. The raw data is not shared here, so the log shows the full output behind the posts.

## Changes since the code was first posted here

I updated the numbers twice, based on reader feedback and more show results. All three logs are posted so you can compare them.

| Version | Dressage tests | Moved up without the MER* | Log | Code |
|---|---|---|---|---|
| Original, December 18, 2026 | about 422,000 | 48% | [log](mer_parts4_8_public_original.log) | [code](https://github.com/datadrivendressage/cost-series-and-eventing-safety/blob/0a26636b696fe4e75db926d189538e4ace242277/mer_parts4_8_public.do) |
| First update, December 19, 2026 | about 463,000 | 47% | [log](mer_parts4_8_public_update1.log) | [code](https://github.com/datadrivendressage/cost-series-and-eventing-safety/blob/9589e08a31795a402969c08802c85009aa5c9a06/mer_parts4_8_public.do) |
| Second update, December 23, 2026 | about 659,000 | 46% | [log](mer_parts4_8_public.log) | [code](mer_parts4_8_public.do) |

*Riders with 10 or more tests at the level below, moving up to Third, Fourth or PSG.

**First update (December 19)**
- **Parts 4-5:** fixed the comparison year in the year-by-year charts for US vs. other countries and USEA vs. the other groups. They now compare with 2022, the year before eventing's new MERs, as they were meant to. The original log compared with the last year instead.
- **Parts 4-5:** the log now includes the extra checks (sections E10 to E12).
- **Part 8:** more show results.

**Second update (December 23)**, almost all in Part 8
- **More show results.** One of the three sources now goes back to 2019 (before, it started in 2024).
- **Riders already at the level.** Added riders already showing at Third, Fourth or PSG, not just riders moving up.
- **Regional Championships.** Added how many riders at regionals don't have the MER.
- **FEI levels and a more generous version of the MER.** Added both to the first chart.
- **National totals.** Now scaled to USDF's published number of rides for 2025 (before, 2019).
- **Parts 4-7** are the same, apart from very small differences in one Part 5 check (falls for riders new to Preliminary).

## Disclaimer

All analyses are independent and not affiliated with or endorsed by USDF or USEF. Results are reported ONLY in aggregate. No individual records, score sheets, or original content are published. All conclusions are my own, and calculations were done in Claude; Stata code is posted here.

**Work in progress.** The underlying data is still being collected and cleaned. Numbers in posts reflect the data available when each post was written and may change slightly as more results are added. Any changes to published numbers will be noted.

**About this code.** The do-file is shared so readers can see exactly how each number was calculated. It is written for Stata 16. File paths are placeholders, and the raw data files are not included.

**Found an error?** Please open an issue. I'll check it and post a correction if needed.
