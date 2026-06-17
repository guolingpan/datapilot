
-- 正常执行
insert overwrite ads.ads_bs_day_stats_v2 PARTITION(dt='${date_var}')
SELECT
    '${date_var}' as dt,
    sum( t1.all_income ) AS all_income,
    sum( t1.all_pay ) AS all_pay,
    sum( t1.all_ad_income ) AS all_ad_income,
    sum( t1.spend ) AS all_cost,
    sum( t1.all_order ) AS all_order,
    sum( t1.all_subscription ) AS all_subscription,
    sum( t1.all_income_fix ) AS all_income_fix,
    sum( t1.all_ad_income_fix ) AS all_ad_income_fix,
    sum( t1.all_subscription_net) + sum(t1.all_ad_income_fix)+ sum(case when t1.dt < '2024-01-05' then t1.all_order*0.85 else t1.all_order*0.7 end) AS all_income_net ,
    sum(t1.spend_net) AS all_cost_net ,
    now() as create_time,
    now() as update_time
FROM
    ads.ads_bs_day_report_v2 t1
WHERE t1.dt = '${date_var}';
