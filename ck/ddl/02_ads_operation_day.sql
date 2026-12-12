CREATE TABLE IF NOT EXISTS ads.ads_operation_day
(
    stat_date        Date,
    pay_amount       Decimal(18, 2),
    pay_order_cnt    UInt32,
    pay_user_cnt     UInt32,
    pay_item_cnt     UInt32,
    pay_aov          Nullable(Float64),
    pay_arpu         Nullable(Float64),
    refund_amount    Decimal(18, 2),
    net_amount       Decimal(18, 2),
    new_pay_user_cnt UInt32,
    old_user_ratio   Nullable(Float64),
    ver              UInt32 DEFAULT 1
)
ENGINE = ReplacingMergeTree(ver)
ORDER BY stat_date;
