-- FineBI 做"日期范围支付用户数去重"必须用这张表，不能把每日 UV 相加
CREATE DATABASE IF NOT EXISTS ads;
CREATE TABLE IF NOT EXISTS ads.dws_user_pay_day
(
    pay_date       Date,
    user_id        UInt64,
    pay_amount     Decimal(18, 2),
    pay_order_cnt  UInt32,
    pay_item_cnt   UInt32,
    first_pay_date Date,
    ver            UInt32 DEFAULT 1
)
ENGINE = ReplacingMergeTree(ver)
ORDER BY (pay_date, user_id);
