CREATE TABLE IF NOT EXISTS ads.ads_province_day
(
    pay_date     Date,
    province     String,
    pay_amount   Decimal(18, 2),
    pay_item_cnt UInt32,
    ver          UInt32 DEFAULT 1
)
ENGINE = ReplacingMergeTree(ver)
ORDER BY (pay_date, province);
