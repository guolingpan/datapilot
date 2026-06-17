

-- tmp1


insert overwrite ads.ads_bs_income_reg_day_report_v3 PARTITION(dt='${date_var}')

with   tmp_ads_bs_income_reg_day_report_v3_t1  as
(
    SELECT
        COALESCE(b.dt,c.dt)   reg_date,
        '${date_var}' as dt,
        ifnull(a.country_code,'') AS country_code,
        ifnull(a.campaign_id,'') AS campaign_id,
        ifnull(a.platform,0) platform,
        SUM(dollar) AS all_pay,
        SUM(order_dollar) AS all_order,
        SUM(subscription_dollar) AS all_subscription,
        SUM(a.subscription_net) AS all_subscription_net,
        count(DISTINCT if(a.type = 'order',a.user_id,null))  order_user_count,
        count(DISTINCT if(a.type = 'subscription',a.user_id,null))  subscription_user_count,
			-- 新增内购净收入 ----
			sum(pay_net_amt)  as pay_net_amt
    FROM (
        SELECT
            user_id,
            pay_amt dollar,
            dt,
            country_code,
            pay_amt AS order_dollar,
            user_id AS order_user_id,
            0 AS subscription_dollar,
            NULL AS subscription_user_id,
            campaign_id,
            platform,
            ad_match_id,
            0 AS subscription_net,
            'order' type,
			-- 新增内购净收入 ----
			pay_net_amt 

        FROM dwm.dwm_trade_user_order_1d  WHERE dt = '${date_var}'
        UNION ALL
        SELECT
            user_id,
            pay_amt AS dollar,
            dt,
            country_code,
            0 AS order_dollar,
            NULL AS order_user_id,
            pay_amt AS subscription_dollar,
            user_id AS subscription_user_id,
            campaign_id,
            platform,
            ad_match_id,
            pay_net_amt AS subscription_net,
            'subscription' type,
			0  as pay_net_amt
        FROM dwm.dwm_trade_user_subscribe_1d
        WHERE dt  = '${date_var}'
    ) a
    LEFT OUTER JOIN dwd.dwd_ad_bs_ad_match_view b ON b.id = a.ad_match_id AND b.campaign_id IS NOT NULL  AND b.dt = a.dt
    LEFT OUTER JOIN dim.dim_user_account_view c ON c.user_id = a.user_id

    WHERE c.user_id not in (select user_id from dim.dim_white_device_view)
    and c.device_code not in (select device_code from dim.dim_white_device_view)
    GROUP BY
        reg_date,
        ifnull(a.country_code,''),
        ifnull(a.campaign_id,''),
        ifnull(a.platform,0)
)



--tmp2

,tmp_ads_bs_income_reg_day_report_v3_t2  as
(
SELECT
    tb.reg_date,
    tb.dt,
    ifnull(tb.campaign_id,'') campaign_id,
    ifnull(tb.country_code,'') country_code,
    ifnull(tb.platform,0) platform,
    SUM(tb.dollar) AS all_ad_income,
    SUM(ifnull(tb.dollar * rate.rate,tb.dollar)) AS all_ad_income_fix

FROM (
    SELECT DISTINCT
        hu.user_id,
        ecpm AS dollar,
        ad_unit_id  AS ad_unit_id,
        DATE(hel.dt) AS dt,
        COALESCE(
            vam.dt  ,
            hu.dt
        ) AS reg_date,
        COALESCE(hu.country_code, '') AS country_code,
        hel.campaign_id AS campaign_id,
        hel.platform
    FROM
        dwm.dwm_ad_user_ad_revenue_1d hel
    LEFT JOIN
        (SELECT  CAST(user_id AS  int) AS user_id, dt, country_code FROM dim.dim_user_account_view) hu
        ON hel.user_id = hu.user_id
    LEFT JOIN
        (SELECT id, dt FROM dwd.dwd_ad_bs_ad_match_view WHERE campaign_id IS NOT NULL AND campaign_id <> '') vam
        ON ifnull(hel.ad_match_id,'') = ifnull(vam.id,'')
    WHERE  hel.dt = '${date_var}'
        AND ecpm > 0
) tb
      left join dim.dim_admob_amt_fix_rate_info rate on tb.dt = rate.dt and ifnull(tb.country_code,'') = ifnull(rate.country_code,'') and tb.ad_unit_id = rate.ad_unit
GROUP BY
    tb.reg_date,
    tb.dt,
    ifnull(tb.country_code,''),
    ifnull(tb.campaign_id,''),
    ifnull(tb.platform,0)
)




-- drop table  ads.ads_bs_income_reg_day_report_v3;
-- CREATE  TABLE  ads.ads_bs_income_reg_day_report_v3 (
-- `dt`                date       COMMENT '统计日期',
-- `reg_date`                 varchar(11)       COMMENT '注册日期',
-- `country_code`             varchar(10)     COMMENT '投放国家',
-- `campaign_id`              varchar(50)     COMMENT '推广系列Id',
-- `platform`                 bigint     COMMENT '平台 1-安卓 2-ios',
-- `all_income`               double     COMMENT '总收入',
-- `all_pay`                  double     COMMENT '内购+订阅总收入',
-- `all_ad_income`            double     COMMENT '广告总收入',
-- `days`                     bigint     COMMENT '注册日期和统计日期差值',
-- `create_time`              dateTime   COMMENT '创建时间',
-- `update_time`              dateTime   COMMENT '更新时间',
-- `all_order`                double     COMMENT '内购收入',
-- `all_subscription`         double     COMMENT '订阅收入',
-- `all_subscription_net`     double     COMMENT '订阅净收入',
-- `order_user_count`         bigint     COMMENT '内购用户数',
-- `subscription_user_count`  bigint     COMMENT '订阅用户数',
-- `all_income_fix`           double     COMMENT '总收入（修正后）',
-- `all_ad_income_fix`        double     COMMENT '广告总收入（修正后）',
-- `pay_net_amt`     double     COMMENT '内购净收入'

-- )
-- PRIMARY KEY(`dt`,`reg_date`, `country_code`,`campaign_id`)
-- PARTITION BY date_trunc('day', dt);


select
COALESCE(t1.dt,t2.dt)                                                    dt
,COALESCE(t1.reg_date,t2.reg_date,'')                                                  reg_date
,COALESCE(t1.country_code,t2.country_code,'')                                          country_code
,substring(COALESCE(t1.campaign_id,t2.campaign_id,''),1,50)                            campaign_id
,COALESCE(t1.platform,t2.platform,0)                            platform
,ifnull(max(t1.all_pay),0) + ifnull(max(t2.all_ad_income),0)                           all_income
,max(t1.all_pay)                                                                       all_pay
,max(t2.all_ad_income)                                                                 all_ad_income
,datediff(COALESCE(t1.dt,t2.dt),COALESCE(t1.reg_date,t2.reg_date,''))    days
,'2024-09-09 10:11:10'                                                                 create_time
,now()                                                                                 update_time
,ifnull(max(t1.all_order),0)                                                           all_order
,ifnull(max(t1.all_subscription),0)                                                    all_subscription
,ifnull(max(t1.all_subscription_net),0)                                                all_subscription_net
,ifnull(max(t1.order_user_count),0)                                                    order_user_count
,ifnull(max(t1.subscription_user_count),0)                                             subscription_user_count
,ifnull(max(t1.all_pay),0) + ifnull(max(t2.all_ad_income_fix),0)                       all_income_fix
,ifnull(max(t2.all_ad_income_fix),0)                                                   all_ad_income_fix
,ifnull(max(t1.pay_net_amt),0)                                                         pay_net_amt

from              tmp_ads_bs_income_reg_day_report_v3_t1 t1
full outer join   tmp_ads_bs_income_reg_day_report_v3_t2 t2
on t1.reg_date = t2.reg_date and t1.dt and t2.dt and ifnull(t1.country_code,'') = ifnull(t2.country_code,'')  and ifnull(t1.campaign_id,'') = ifnull(t2.campaign_id,'') and ifnull(t1.platform,0) = ifnull(t2.platform,0)

group by

COALESCE(t1.dt,t2.dt)
,COALESCE(t1.reg_date,t2.reg_date,'')
,COALESCE(t1.country_code,t2.country_code,'')
,substring(COALESCE(t1.campaign_id,t2.campaign_id,''),1,50)
,COALESCE(t1.platform,t2.platform,0)