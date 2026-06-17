
INSERT overwrite ads.ads_bs_day_report_v2_bak PARTITION(dt='${date_var}')
select * from
    (select ifnull(t1.dt,''),
            ifnull(t1.country_code,''),
            ifnull(t1.campaign_id,''),
            '',
            ifnull(spend,0.00000),
            ifnull(spend_net,0.00000),
            ifnull(clicks,0),
            ifnull(impressions,0),
            ifnull(gross_impressions,0),
            ifnull(pv,0),
            ifnull(button_clicks,0),
            (ifnull(all_pay,0.00000)+ifnull(all_ad_income,0.00000)) as all_income,
            ifnull(all_pay,0.00000),
            ifnull(all_ad_income,0.00000),
            (ifnull(new_user_pay,0.00000)+ifnull(new_ad_income,0.00000)) as new_user_income,
            ifnull(new_user_pay,0.00000),
            ifnull(new_ad_income,0.00000),
            ifnull(new_user_count,0),
            ifnull(new_user_pay_count,0),
            ifnull(pay_user_count,0),
            ifnull(active_user_count,0),
            ifnull(cost_update_time,now()),
            ifnull(new_user_ad_count,0),
            ifnull(user_ad_count,0),
            ifnull(all_order,0.00000),
            ifnull(all_subscription,0.00000),
            ifnull(new_user_order,0.00000),
            ifnull(new_user_subscription,0.00000),
            ifnull(order_user_count,0),
            ifnull(subscription_user_count,0),
            ifnull(new_user_order_count,0),
            ifnull(new_user_subscription_count,0),
            now(),
            now(),
            (ifnull(all_pay,0.00000)+ifnull(all_ad_income_fix,0.00000)) as all_income_fix,
            ifnull(all_ad_income_fix,0.00000),
            (ifnull(new_user_pay,0.00000)+ifnull(new_ad_income_fix,0.00000)) as new_user_income_fix,
            ifnull(new_ad_income_fix,0.00000),
            ifnull(all_subscription_net,0.00000),
            ifnull(new_user_subscription_net,0.00000),
            ifnull(subscription_refund_count,0),
            ifnull(new_user_subscription_refund_count,0)
     from
         dwd.dwd_ad_revenue_1d t1
             left outer join
         dwd.dwd_payment_data_1d t2
         on t1.campaign_id = t2.campaign_id and t1.country_code = t2.country_code and t1.dt = t2.dt
             left outer join
         dwd.dwd_report_tmp_1d t3
         on t1.campaign_id = t3.campaign_id and t1.country_code = t3.country_code and t1.dt = t3.dt
     where t1.dt = '${date_var}') t5
union
(select ifnull(t1.dt,''),
        ifnull(t1.country_code,''),
        ifnull(t1.campaign_id,''),
        '',
        ifnull(spend,0.00000),
        ifnull(spend_net,0.00000),
        ifnull(clicks,0),
        ifnull(impressions,0),
        ifnull(gross_impressions,0),
        ifnull(pv,0),
        ifnull(button_clicks,0),
        (ifnull(all_pay,0.00000)+ifnull(all_ad_income,0.00000)) as all_income,
        ifnull(all_pay,0.00000),
        ifnull(all_ad_income,0.00000),
        (ifnull(new_user_pay,0.00000)+ifnull(new_ad_income,0.00000)) as new_user_income,
        ifnull(new_user_pay,0.00000),
        ifnull(new_ad_income,0.00000),
        ifnull(new_user_count,0),
        ifnull(new_user_pay_count,0),
        ifnull(pay_user_count,0),
        ifnull(active_user_count,0),
        ifnull(cost_update_time,now()),
        ifnull(new_user_ad_count,0),
        ifnull(user_ad_count,0),
        ifnull(all_order,0.00000),
        ifnull(all_subscription,0.00000),
        ifnull(new_user_order,0.00000),
        ifnull(new_user_subscription,0.00000),
        ifnull(order_user_count,0),
        ifnull(subscription_user_count,0),
        ifnull(new_user_order_count,0),
        ifnull(new_user_subscription_count,0),
        now(),
        now(),
        (ifnull(all_pay,0.00000)+ifnull(all_ad_income_fix,0.00000)) as all_income_fix,
        ifnull(all_ad_income_fix,0.00000),
        (ifnull(new_user_pay,0.00000)+ifnull(new_ad_income_fix,0.00000)) as new_user_income_fix,
        ifnull(new_ad_income_fix,0.00000),
        ifnull(all_subscription_net,0.00000),
        ifnull(new_user_subscription_net,0.00000),
        ifnull(subscription_refund_count,0),
        ifnull(new_user_subscription_refund_count,0)
 from
     dwd.dwd_payment_data_1d t1
         left outer join
     dwd.dwd_ad_revenue_1d t2
     on t1.campaign_id = t2.campaign_id and t1.country_code = t2.country_code and t1.dt = t2.dt
         left outer join
     dwd.dwd_report_tmp_1d t3
     on t1.campaign_id = t3.campaign_id and t1.country_code = t3.country_code and t1.dt = t3.dt
 where t1.dt = '${date_var}')
union
(select ifnull(t1.dt,''),
        ifnull(t1.country_code,''),
        ifnull(t1.campaign_id,''),
        '',
        ifnull(spend,0.00000),
        ifnull(spend_net,0.00000),
        ifnull(clicks,0),
        ifnull(impressions,0),
        ifnull(gross_impressions,0),
        ifnull(pv,0),
        ifnull(button_clicks,0),
        (ifnull(all_pay,0.00000)+ifnull(all_ad_income,0.00000)) as all_income,
        ifnull(all_pay,0.00000),
        ifnull(all_ad_income,0.00000),
        (ifnull(new_user_pay,0.00000)+ifnull(new_ad_income,0.00000)) as new_user_income,
        ifnull(new_user_pay,0.00000),
        ifnull(new_ad_income,0.00000),
        ifnull(new_user_count,0),
        ifnull(new_user_pay_count,0),
        ifnull(pay_user_count,0),
        ifnull(active_user_count,0),
        ifnull(cost_update_time,now()),
        ifnull(new_user_ad_count,0),
        ifnull(user_ad_count,0),
        ifnull(all_order,0.00000),
        ifnull(all_subscription,0.00000),
        ifnull(new_user_order,0.00000),
        ifnull(new_user_subscription,0.00000),
        ifnull(order_user_count,0),
        ifnull(subscription_user_count,0),
        ifnull(new_user_order_count,0),
        ifnull(new_user_subscription_count,0),
        now(),
        now(),
        (ifnull(all_pay,0.00000)+ifnull(all_ad_income_fix,0.00000)) as all_income_fix,
        ifnull(all_ad_income_fix,0.00000),
        (ifnull(new_user_pay,0.00000)+ifnull(new_ad_income_fix,0.00000)) as new_user_income_fix,
        ifnull(new_ad_income_fix,0.00000),
        ifnull(all_subscription_net,0.00000),
        ifnull(new_user_subscription_net,0.00000),
        ifnull(subscription_refund_count,0),
        ifnull(new_user_subscription_refund_count,0)
 from
     dwd.dwd_report_tmp_1d t1
         left outer join
     dwd.dwd_payment_data_1d t2
     on t1.campaign_id = t2.campaign_id and t1.country_code = t2.country_code and t1.dt = t2.dt
         left outer join
     dwd.dwd_ad_revenue_1d t3
     on t1.campaign_id = t3.campaign_id and t1.country_code = t3.country_code and t1.dt = t3.dt
 where t1.dt = '${date_var}')