# Pixida Wortschatz Challenge

Learn 10 German B2–C2 words a day (500 words, 50 days) and compete in a shared ranking.
People join with **just a name**: no account and no password. Each person gets a short
login code so they can continue on another phone.

- **App:** `index.html`, a single file hosted on GitHub Pages
- **Ranking database:** Supabase (free plan), set up with `supabase-setup.sql`

## Setup (about 10 minutes, once)

1. **Create the database.** Sign up at supabase.com, then choose *New project*. Any name
   works; pick region *Frankfurt*.
2. **Run the setup.** Open *SQL Editor*, then *New query*. Paste all of
   `supabase-setup.sql` and click *Run*.
3. **Copy two values.** Go to *Project Settings*, then *API*, and copy:
   - the Project URL, e.g. `https://abcd1234.supabase.co`
   - the `anon` `public` key
4. **Paste them into `index.html`.** Near the top of the script:
   ```js
   const SUPABASE_URL='https://abcd1234.supabase.co';
   const SUPABASE_ANON_KEY='eyJ...';
   ```
   The anon key is meant to be public. The database only allows the three safe actions
   in the SQL file (join, log in, finish a day).
5. **Turn on GitHub Pages.** In the repository, go to *Settings*, then *Pages*. Set
   *Source* to *Deploy from a branch*, choose `main` and `/ (root)`, and click *Save*.
   After about a minute the app is live at `https://<your-user>.github.io/<repo>/`.
6. **Share the link.** On a phone, use *Add to Home screen* and the app opens full screen
   with its own icon.

## Rules built into the database

- Names are unique (Anna and anna count as the same name).
- One day of words per calendar day (Berlin time), so nobody can rush ahead.
- Each day adds 10 words, plus up to 20 points: 10 from the quick check and 10 from
  first-try answers in the story.
- Streaks count consecutive days.
- Nobody can read or change other people's login codes.

## Moderation

In Supabase, go to *Table Editor* and open `players`. From there you can rename or
delete an entry.
