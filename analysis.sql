-- Darkwood Secrets | Game monetization analysis
-- Sofiia Kogan | PostgreSQL | Yandex Practicum case study

-- 1. Check the input grain and classify recorded transaction amounts.
SELECT
    (SELECT COUNT(*) FROM fantasy.users) AS player_rows,
    (SELECT COUNT(*) - COUNT(DISTINCT id) FROM fantasy.users) AS extra_or_null_player_ids,
    COUNT(*) AS event_rows,
    COUNT(*) - COUNT(DISTINCT transaction_id) AS extra_or_null_transaction_ids,
    COUNT(*) FILTER (WHERE amount IS NULL) AS missing_amount_rows,
    COUNT(*) FILTER (WHERE amount < 0) AS negative_amount_rows,
    COUNT(*) FILTER (WHERE amount = 0) AS zero_amount_rows,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE amount = 0) / NULLIF(COUNT(*), 0),
        4
    ) AS zero_amount_pct_of_event_rows,
    COUNT(*) FILTER (WHERE amount > 0) AS positive_amount_rows
FROM fantasy.events;

-- 2. Real-money currency buyers, overall and by character race.
SELECT
    CASE WHEN GROUPING(u.race_id) = 1 THEN 'All players'
         ELSE COALESCE(r.race, 'Unknown race') END AS segment,
    COUNT(*) AS players,
    COUNT(*) FILTER (WHERE u.payer = 1) AS currency_payers,
    COUNT(*) FILTER (WHERE u.payer IS NULL OR u.payer NOT IN (0, 1)) AS unknown_payer_status,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE u.payer = 1)
        / NULLIF(COUNT(*) FILTER (WHERE u.payer IN (0, 1)), 0),
        2
    ) AS currency_payer_pct_among_known
FROM fantasy.users AS u
LEFT JOIN fantasy.race AS r ON r.race_id = u.race_id
GROUP BY GROUPING SETS ((), (u.race_id, r.race))
ORDER BY GROUPING(u.race_id) DESC, currency_payer_pct_among_known DESC NULLS LAST, segment;

-- 3. Describe positive item purchases in units of in-game currency.
SELECT
    COUNT(*) AS item_purchases,
    SUM(amount::numeric) AS total_in_game_spend,
    MIN(amount) AS min_purchase_amount,
    ROUND(AVG(amount)::numeric, 2) AS mean_purchase_amount,
    ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY amount)::numeric, 2) AS median_purchase_amount,
    ROUND(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY amount)::numeric, 2) AS p95_purchase_amount,
    MAX(amount) AS max_purchase_amount,
    ROUND(STDDEV_SAMP(amount)::numeric, 2) AS purchase_amount_stddev
FROM fantasy.events
WHERE amount > 0;

-- 4. Rank items by their share of positive-amount purchases.
-- Item reach uses all distinct item buyers as the denominator.
WITH positive_purchases AS (
    SELECT id, item_code
    FROM fantasy.events
    WHERE amount > 0
),
item_totals AS (
    SELECT item_code, COUNT(*) AS purchases, COUNT(DISTINCT id) AS buyers
    FROM positive_purchases
    GROUP BY item_code
),
overall AS (
    SELECT COUNT(*) AS purchases, COUNT(DISTINCT id) AS buyers
    FROM positive_purchases
)
SELECT
    s.item_code,
    COALESCE(i.game_items, 'Unknown item') AS item,
    s.purchases,
    s.buyers,
    ROUND(100.0 * s.purchases / NULLIF(o.purchases, 0), 2) AS purchase_share_pct,
    ROUND(100.0 * s.buyers / NULLIF(o.buyers, 0), 2) AS item_buyer_reach_pct
FROM item_totals AS s
CROSS JOIN overall AS o
LEFT JOIN fantasy.items AS i ON i.item_code = s.item_code
ORDER BY s.purchases DESC, s.item_code;

-- 5. Compare item buying by character race at one row per player.
-- Buy rate includes all players. Spend and frequency use item buyers only.
WITH purchases_by_player AS (
    SELECT
        id,
        COUNT(*) AS purchases,
        AVG(amount) AS mean_purchase_amount,
        SUM(amount::numeric) AS total_in_game_spend
    FROM fantasy.events
    WHERE amount > 0
    GROUP BY id
)
SELECT
    COALESCE(r.race, 'Unknown race') AS character_race,
    COUNT(*) AS players,
    COUNT(p.purchases) AS item_buyers,
    ROUND(100.0 * COUNT(p.purchases) / NULLIF(COUNT(*), 0), 2) AS item_buyer_pct,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE p.purchases IS NOT NULL AND u.payer = 1)
        / NULLIF(COUNT(*) FILTER (WHERE p.purchases IS NOT NULL AND u.payer IN (0, 1)), 0),
        2
    ) AS currency_payer_pct_among_item_buyers_with_known_status,
    ROUND(AVG(p.purchases), 2) AS mean_purchases_per_item_buyer,
    ROUND(AVG(p.mean_purchase_amount)::numeric, 2) AS mean_of_buyers_purchase_averages,
    ROUND(AVG(p.total_in_game_spend)::numeric, 2) AS mean_total_in_game_spend_per_item_buyer
FROM fantasy.users AS u
LEFT JOIN purchases_by_player AS p ON p.id = u.id
LEFT JOIN fantasy.race AS r ON r.race_id = u.race_id
GROUP BY u.race_id, r.race
ORDER BY character_race, u.race_id;
