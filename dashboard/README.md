# NearBuy – Supermarket Dashboard

The website supermarket owners use to answer customer orders from the NearBuy phone app.
It uses the same Supabase project as the app (`src/supabase.js`).

## Run it

```
cd dashboard
npm install
npm run dev
```

Then open http://localhost:5173 and sign in with a supermarket owner account
(a user whose id is the `owner_id` of a row in the `supermarkets` table).

## Pages

- **Incoming orders** – live list of `orders` with `final_status = 'pending'`.
- **Send offer** – mark each item available, set your price and delivery time; saves a row in `order_responses`
  (`accepted` / `partially_accepted` / `declined`), which the phone app shows to the customer live.
- **My offers** – your sent offers, and whether the customer chose you (`orders.selected_response_id`).
- **Shop profile** – your shop's details.

English and Arabic (right-to-left) are built in.

## Build for hosting

`npm run build` makes the site in `dist/`. When hosting it, send every unknown path to `index.html`
(single-page app), e.g. a `_redirects` file on Netlify or a rewrite on Vercel.
