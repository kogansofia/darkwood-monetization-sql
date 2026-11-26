# Darkwood Secrets | Game Monetization Analysis in PostgreSQL

**Sofiia Kogan** · [Yandex Practicum](https://practicum.yandex.com/courses/data-analyst/) portfolio case study

Which character-race segments are more likely to buy in-game currency with real money, and what do players buy with that currency? This project compares currency payer rates, in-game purchase activity and item popularity.

## Findings

The tables summarize results recorded in the original coursework. The revised SQL was tested on sample data. Reproducing the coursework figures requires access to the course database.

### Character-race segments

| Metric | Selected results |
| --- | --- |
| Currency payer rate among all players in the segment | Demon (about 19%), Elf (about 16%). The coursework reports these rates to whole percentages. |
| Currency payer rate among item buyers in the segment | Demon (19.95%), Northman (18.21%), Human (18.01%) |
| Mean item purchases per item buyer | Human (121.40), Angel (106.80), Hobbit (86.13) |
| Mean total in-game spend per item buyer | Northman (62,520.66), Elf (53,761.65), Human (48,941.01) |

The segment that leads on purchase frequency differs from the segment that leads on spend per buyer. The reported currency payer rates differ by about 3 percentage points from highest to lowest. The analysis did not test that difference for statistical significance. Progression, playtime and player mix could also contribute to differences in item buying.

### Most purchased items

| Item | Purchases | Share of purchases | Reach among item buyers |
| --- | ---: | ---: | ---: |
| Book of Legends | 1,004,516 | 76.87% | 88.41% |
| Bag of Holding | 271,875 | 20.81% | 86.77% |
| Necklace of Wisdom | 13,828 | 1.06% | 11.80% |

The first two items account for **97.68% of positive-amount purchases** based on the reported shares. A player can contribute to the reach of multiple items.

The coursework counted 1,307,678 transaction IDs, including 907 zero-amount events. The SQL reports them separately and uses positive-amount transactions for purchase and spend metrics. The coursework recorded a substantial gap between mean and median purchase amounts. Query 3 reports both alongside the 95th percentile to show how larger purchases affect the average.

## Marketing next step

Test a first-purchase offer among eligible players who have yet to buy currency. Randomize within character race if the test needs balanced representation across races. Measure first real-money currency purchase conversion and real-money revenue per eligible player. Track in-game spend separately so the team can distinguish offer performance from item consumption.

## Data and execution

The PostgreSQL queries in [analysis.sql](analysis.sql) use four tables from the course database.

| Table | Grain and fields used |
| --- | --- |
| `fantasy.users` | One row per player, with player ID, character-race ID and currency payer flag |
| `fantasy.events` | One row per item transaction, with transaction ID, player ID, item code and amount in in-game currency |
| `fantasy.race` | One row per character-race ID |
| `fantasy.items` | One row per item code |

With read access to the course database, run the script in a PostgreSQL SQL editor or from your terminal.

```sh
psql -X -v ON_ERROR_STOP=1 -d your_database -f analysis.sql
```

The first query audits ID counts and zero, negative and missing amounts. Check table grain before interpreting the remaining results. Currency payer rates use players with known payer status. Item spending and purchase frequency use players with at least one positive-amount purchase as their denominator. The course dataset is not included in this repository.
