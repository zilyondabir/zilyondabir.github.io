# Zilyonda Bir

A Turkish daily word game: 7 categories, 20 seconds each. The rarer your valid answer, the more points you get.

It's a static website (no build step, no server) that phones can install like an app. Real player answers are counted in a free Supabase database. Without Supabase it still works, using built-in estimates.

## Files

| File | What it is |
|---|---|
| `index.html` | The whole game: question bank, matching, scoring, screens |
| `config.js` | Your Supabase URL and public key (empty = estimates only) |
| `supabase/schema.sql` | Database tables, security rules and the two functions the game calls |
| `manifest.webmanifest`, `sw.js`, `icons/` | Make it installable and open offline |

## Setup

### 1. Supabase (the database)

1. Sign up at [supabase.com](https://supabase.com) and create a new project (free plan). Pick a region close to Turkey, e.g. Frankfurt.
2. Open **SQL Editor → New query**, paste all of `supabase/schema.sql`, click **Run**.
3. Open **Project Settings → API** (or the **Connect** button) and copy:
   - **Project URL** → `supabaseUrl` in `config.js`
   - **Publishable key** (`sb_publishable_...`), or the legacy **anon public** key → `supabaseKey` in `config.js`

   Never use the `service_role` / secret key in `config.js`.

### 2. GitHub Pages (the website)

1. On [github.com](https://github.com), create a new **public** repository called `zilyonda-bir` (no README, no .gitignore).
2. Push this folder to it:
   ```
   git remote add origin https://github.com/<your-username>/zilyonda-bir.git
   git push -u origin main
   ```
3. In the repo: **Settings → Pages → Build and deployment → Source: Deploy from a branch → Branch: `main`, folder `/ (root)` → Save**.
4. After a minute the game is live at `https://<your-username>.github.io/zilyonda-bir/`.

### 3. Install on a phone

- **iPhone (Safari):** Share → Add to Home Screen
- **Android (Chrome):** ⋮ menu → Install app / Add to Home screen

## Wikidata checking

For open-ended categories (`sarkici`, `futbolcu`, `yazar`, `film`, `dizi`, `bilim`, `sehir`), an answer that isn't in the list is looked up on [Wikidata](https://www.wikidata.org) from the player's browser. It's accepted only if a closely matching item fits the category's rule (for example: a person whose occupation is musician and whose citizenship is Turkey, or a band from Turkey). The rules are the `WIKI` object in `index.html`.

- Accepted answers start as rare (worth 100) until real players make them common.
- They're also logged to `unknown_answers` as `wikidata: <name>`, so query 3 shows good candidates to add to the list.
- If Wikidata can't be reached, the answer is simply rejected, as before.

## How real data is used

- Each player gets a random anonymous id stored in their browser. No names, no accounts.
- Each answer is counted once per player, per question, per day (Istanbul time).
- Shown percentages blend the built-in estimates (worth 100 imaginary players) with real counts, so the first few players don't swing everything to 100%. Real data takes over as it grows.
- Valid answers not on the list are rejected in the game but saved to `unknown_answers`, so you can add good ones to the question bank.
- Players can't read or change the tables directly. They can only call `submit_answer` (add one answer, get totals) and `log_unknown`.

Useful queries in the Supabase SQL Editor:

```sql
-- Most common answers
select question_id, answer_key, count(*) from answers group by 1, 2 order by 3 desc limit 50;

-- Candidates to add to the question bank
select * from unknown_answers order by times desc limit 50;
```

## Updating the game

Edit `index.html`, commit and push. Visitors get the new version on their next visit (the service worker checks the server first and only uses its cached copy offline). Bump `VERSION` in `sw.js` when you add or rename files.

## Known limits

- Someone determined could inflate counts by clearing their browser data or scripting requests. Fine for a game among friends; if it gets popular, add Supabase anonymous sign-in or rate limiting.
- Question ids (`id: "meyve"` etc.) are what the database counts by. Don't rename them, or that question's counts start from zero.
- Daily categories: up to day #334 they came from the first 24 categories; from #335 they come from all categories and never repeat the previous day's. To add a category, append it to the end of `BANK` (never insert in the middle or reorder, or past days' categories change).
