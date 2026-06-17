
/*

CREATE TABLE `ads_bs_day_report_v3` (
  `dt` date NOT NULL COMMENT "日期",
  `country_code` varchar(10) NOT NULL COMMENT "投放国家",
  `campaign_id` varchar(100) NOT NULL COMMENT "推广系列Id",
  `platform` bigint(20) NOT NULL COMMENT "平台 1-安卓 2-ios",
  `campaign_name` varchar(65533) NOT NULL COMMENT "推广系列名称",
  `spend` double NULL COMMENT "总消耗",
  `clicks` varchar(65533) NULL COMMENT "",
  `impressions` varchar(65533) NULL COMMENT "",
  `gross_impressions` varchar(65533) NULL COMMENT "",
  `pv` bigint(20) NULL COMMENT "落地页PV",
  `button_clicks` bigint(20) NULL COMMENT "按钮点击次数",
  `all_income` double NULL COMMENT "总收入",
  `all_pay` double NULL COMMENT "内购总收入",
  `all_ad_income` double NULL COMMENT "广告总收入",
  `new_user_income` double NULL COMMENT "新用户收入",
  `new_user_pay` double NULL COMMENT "新用户内购收入",
  `new_ad_income` double NULL COMMENT "新用户广告收入",
  `new_user_count` bigint(20) NULL COMMENT "新增用户数",
  `new_user_pay_count` bigint(20) NULL COMMENT "新增充值用户数",
  `pay_user_count` bigint(20) NULL COMMENT "充值用户数",
  `active_user_count` bigint(20) NULL COMMENT "活跃用户数",
  `create_time` datetime NULL COMMENT "创建时间",
  `update_time` datetime NULL COMMENT "更新时间",
  `cost_update_time` datetime NULL COMMENT "消耗更新时间",
  `new_user_ad_count` bigint(20) NULL COMMENT "新增广告用户数",
  `user_ad_count` bigint(20) NULL COMMENT "广告用户数",
  `all_order` double NULL COMMENT "内购收入",
  `all_subscription` double NULL COMMENT "订阅收入",
  `all_subscription_net` double NULL COMMENT "订阅净收入",
  `new_user_order` double NULL COMMENT "新用户内购收入",
  `new_user_subscription` double NULL COMMENT "新用户订阅收入",
  `new_user_subscription_net` double NULL COMMENT "新用户订阅净收入",
  `order_user_count` bigint(20) NULL COMMENT "内购用户数",
  `subscription_user_count` bigint(20) NULL COMMENT "订阅用户数",
  `new_user_order_count` bigint(20) NULL COMMENT "新增内购用户数",
  `new_user_subscription_count` bigint(20) NULL COMMENT "新增用订阅户数",
  `all_income_fix` double NULL COMMENT "总收入（修正后）",
  `all_ad_income_fix` double NULL COMMENT "广告总收入（修正后）",
  `new_user_income_fix` double NULL COMMENT "新用户收入（修正后）",
  `new_ad_income_fix` double NULL COMMENT "新用户广告收入（修正后）",
  `subscription_refund_count` bigint(20) NULL COMMENT "退订人数",
  `new_user_subscription_refund_count` bigint(20) NULL COMMENT "新用户退订人数",
  `spend_net` double NULL DEFAULT "0" COMMENT "净消耗",
  `dau` bitmap NULL COMMENT "dau, bitmap 去重",
  `pay_net_amt` double NULL COMMENT "内购净收入",
  `new_user_pay_net_amt` double NULL COMMENT "日新增用户的内购净收入",
  `pay_unt` bitmap NULL COMMENT "充值人数",
  `order_unt` bitmap NULL COMMENT "内购人数",
  `sub_unt` bitmap NULL COMMENT "订阅人数, bitmap 去重",
  `new_unt` bitmap NULL COMMENT "新增人数, bitmap 去重",
  `new_pay_unt` bitmap NULL COMMENT "新用户付费人数",
  `new_order_unt` bitmap NULL COMMENT "新用户充值人数",
  `new_sub_unt` bitmap NULL COMMENT "新用户订阅人数",
  `ad_unt` bitmap NULL COMMENT "广告用户数",
  `new_ad_unt` bitmap NULL COMMENT "新用户广告用户数",
  `refund_unt` bitmap NULL COMMENT "退订人数",
  `new_refund_unt` bitmap NULL COMMENT "新用户退订人数"
) ENGINE=OLAP
PRIMARY KEY(`dt`, `country_code`, `campaign_id`, `platform`)
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `country_code`, `campaign_id`, `platform`) BUCKETS 1



*/


insert overwrite ads.ads_bs_day_report_v3 PARTITION(dt='${date_var}')

with tmp_bs_day_report_v3_t1 as (

  select
        ifnull(b.country_code,'') as country_code,
        ifnull(a.campaign_id ,'') as campaign_id,
        ifnull(a.platform,0)  as platform,
        sum(dollar) as all_pay,
        sum(order_dollar) as all_order,
        sum(subscription_dollar) as all_subscription,
        sum(if(date(b.create_time) = a.dt or c.user_id is not null,a.dollar,0)) as new_user_pay,
        sum(if(date(b.create_time) = a.dt or c.user_id is not null,a.order_dollar,0)) as new_user_order,
        sum(if(date(b.create_time) = a.dt or c.user_id is not null,a.subscription_dollar,0)) as new_user_subscription,
        count(distinct a.user_id) as pay_user_count,
        count(distinct a.order_user_id) as order_user_count,
        count(distinct a.subscription_user_id) as subscription_user_count,

        count(distinct if(date(b.create_time) = a.dt or c.user_id is not null,a.user_id,null))  as new_user_pay_count,
        count(distinct if(date(b.create_time) = a.dt or c.user_id is not null,a.order_user_id,null))  as new_user_order_count,
        count(distinct if(date(b.create_time) = a.dt or c.user_id is not null,a.subscription_user_id,null))  as new_user_subscription_count,

        sum(a.subscription_net) as all_subscription_net,
        sum(if(date(b.create_time) = a.dt or c.user_id is not null,a.subscription_net,0)) as new_user_subscription_net,
        --  新增 内购 净收入 ----
        sum(a.pay_net_amt) as pay_net_amt,
        sum(if(date(b.create_time) = a.dt or c.user_id is not null,a.pay_net_amt,0)) as new_user_pay_net_amt,


        bitmap_agg( a.user_id) as pay_unt,
        bitmap_agg( a.order_user_id) as order_unt,
                -- 新增去重订阅人数 --bitmap
        bitmap_agg( a.subscription_user_id) as sub_unt,
        bitmap_agg(if(date(b.create_time) = a.dt or c.user_id is not null,a.user_id,null))  as new_pay_unt,
        bitmap_agg(if(date(b.create_time) = a.dt or c.user_id is not null,a.order_user_id,null))  as new_order_unt,
        bitmap_agg(if(date(b.create_time) = a.dt or c.user_id is not null,a.subscription_user_id,null))  as new_subscription_unt
    from (
            select
                user_id,
                pay_amt dollar ,
                dt,
                pay_amt as order_dollar,
                user_id as order_user_id,
                0 as subscription_dollar,
                null as subscription_user_id,
                if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,
                platform,
                ad_match_id,
                0 as subscription_net,
                pay_net_amt --  内购净收入
            from dwm.dwm_trade_user_order_1d
            where dt = '${date_var}' and order_status in (2 ,5)-- and user_id =10704113
        union  all
             select
                user_id,
                pay_amt as dollar ,
                dt,
                0 as order_dollar,
                null as order_user_id,
                pay_amt as subscription_dollar,
                user_id as subscription_user_id,
                if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,
                platform,
                ad_match_id,
                pay_net_amt as subscription_net,
                0 as pay_net_amt
            from dwm.dwm_trade_user_subscribe_1d
            where dt = '${date_var}' and status in (1,2,5) -- and user_id =10704113
            ) a
            left outer join dim.dim_user_account_view b on b.user_id = a.user_id
            left outer join (
                select  distinct user_id
                from  dwd.dwd_ad_bs_ad_match_view
                where dt = '${date_var}' and is_valid_report_v3 = 1
            ) c  on c.user_id = a.user_id
            left outer join dim.dim_white_device_view d on (d.device_code = b.device_code   or     d.user_id = b.user_id)
        where d.device_code is null  and  d.user_id is null
        group by
            1,2,3


)

,tmp_bs_day_report_v3_t2  as
(
    SELECT
        tb.statistic_date as dt,
        ifnull(tb.country_code,'') country_code,
        ifnull(tb.campaign_id,'') campaign_id,
        ifnull(tb.platform,0) platform,
        SUM(tb.dollar) all_ad_income,
        SUM(tb.dollar_fix) all_ad_income_fix,
        count(distinct tb.user_id) as user_ad_count,
        SUM(if(tb.reg_date = tb.statistic_date or tb.match_date = tb.statistic_date,tb.dollar,0)) new_ad_income,
        SUM(if(tb.reg_date = tb.statistic_date or tb.match_date = tb.statistic_date,tb.dollar_fix,0)) new_ad_income_fix,
        count(distinct case when tb.reg_date = tb.statistic_date or tb.match_date = tb.statistic_date then tb.user_id else null end) as new_user_ad_count,
        bitmap_agg(tb.user_id) as ad_unt,
        bitmap_agg(case when tb.reg_date = tb.statistic_date or tb.match_date = tb.statistic_date then tb.user_id else null end) as new_ad_unt

    FROM (
            SELECT  hu.user_id,
                            hel.ecpm as dollar,
                            ifnull(hel.ecpm * air.rate,hel.ecpm) as dollar_fix,
                            hel.dt statistic_date,
                            date(hu.create_time) AS reg_date,
                            date(vam.create_time) AS match_date,--   日期少了date函数，如果是时分秒的格式去关联 会导致少数据
                            COALESCE(hu.country_code, '') country_code,
                            hel.campaign_id as campaign_id,
                            hel.platform
            FROM (
                    select
                        *
                    from  dwm.dwm_ad_user_ad_revenue_1d
                    where dt =  '${date_var}' AND ecpm > 0
                ) hel
                    LEFT JOIN (
                select
                    distinct
                    user_id,
                    create_time,
                    ifnull(country_code,'') country_code
                from dim.dim_user_account_view
            ) hu ON hel.user_id = hu.user_id
                    LEFT JOIN (
               select user_id,date(create_time) as dt,max(create_time)  as create_time   from
             dwd.dwd_ad_bs_ad_match_view where date(create_time)='${date_var}' and  campaign_id is not null  and campaign_id!=''  and is_valid_report_v3 = 1
             group by 1,2
            ) vam ON hel.user_id = vam.user_id  and hel.dt=vam.dt

                    left join dim.dim_admob_amt_fix_rate_info air on     hel.dt = air.dt and  ifnull(hel.country_code,'') = ifnull(air.country_code,'') and hel.ad_unit_id = air.ad_unit

        ) tb
    GROUP BY tb.statistic_date,
            ifnull(tb.country_code,''),
            ifnull(tb.campaign_id,''),
            ifnull(tb.platform,0)
)



,tmp_active_user as (


select
a.dt
,a.`event_name`
,a.user_id
,COALESCE(d.campaign_id,c.campaign_id)   `campaign_id`
,COALESCE(d.id,c.id)   `ad_match_id`
,a.platform
,a.`os_version`
,a.`app_version`
,a.`app_language`
,a.`country_code`
from (
    select
    *
    from dwm.dwm_user_wide_active_1d
    where  dt = to_date('${date_var}')
)  a
left join dim.dim_user_account_view b  on a.user_id = b.user_id
left join  (
    select
        id,
        user_id,
        campaign_id,
      short_play_code as  short_play_id
    from
    (
        select
        *,
        row_number() over(partition by user_id order by id desc )  ro
        from dwd.dwd_ad_bs_ad_match_view
        where
        -- is_merge = 2 and
        is_match = 1
    )  t  where ro = 1
) c  on b.user_id = c.user_id
left join (

    select
        id,
        user_id,
        campaign_id,
        short_play_code as  short_play_id
    from
    (
            select
            *,
            row_number() over(partition by user_id,short_play_code  order by create_time desc ) ro
            from dwd.dwd_ad_bs_ad_match_view
            where dt > to_date('${date_var}' - interval 7 day)
            -- and is_merge=2
            and is_match=1
            and is_valid_report_v3 =1
    ) t  where ro = 1

) d on c.user_id = d.user_id and c.short_play_id = d.short_play_id





)


,tmp_bs_day_report_v3_t3 as
(
    SELECT
        ifnull(country_code,'') country_code,
        ifnull(campaign_id,'') campaign_id,
        platform,
        count(distinct user_id) as active_user_count
    FROM  tmp_active_user
    WHERE  dt = '${date_var}'
    group by ifnull(country_code,''),
            ifnull(campaign_id,''),
            platform
)

-- ---------2025.05.14 新增bitmap dau字段 -----------------


,dau_bitmap as
(
    SELECT
        ifnull(country_code,'') country_code,
        ifnull(campaign_id,'') campaign_id,
        platform,
        bitmap_agg(user_id) as dau
    FROM  tmp_active_user
    WHERE  dt = '${date_var}'
    group by 1,2,3
)


-- -- 自然用户
-- ,tmp_bs_day_report_v3_t4  as
-- (
--     select
--         ifnull(a.country_code,'') as country_code,
--         ifnull(b.campaign_id,'')  as campaign_id,
--         ifnull(a.platform,0) as platform,
--         count(distinct a.user_id ) as new_user_count,
--         bitmap_agg(a.user_id) as new_natur_unt
--     from dim.dim_user_account_view a
--             left outer join  dwd.dwd_ad_bs_ad_match_view b on b.user_id = a.user_id  and b.dt<='${date_var}'
--     where a.dt = '${date_var}'
--     and b.campaign_id is null
--     group by
--         ifnull(a.country_code,''),
--         ifnull(b.campaign_id,''),
--         ifnull(a.platform,0)
-- )




-- -- 归因用户
-- ,tmp_bs_day_report_v3_t5 as
-- (
--     select
--         ifnull(a.country_code,'') as country_code,
--         ifnull(b.campaign_id,'')  as campaign_id,
--         ifnull(a.platform,0) as platform,
--         count(distinct a.user_id ) as new_user_count,
--         bitmap_agg(a.user_id) as new_camp_unt
--     from dim.dim_user_account_view a
--     join dwd.dwd_ad_bs_ad_match_view b  on b.user_id = a.user_id
--         and b.is_valid_report_v3 = 1
--     where  b.dt = '${date_var}'
--     and b.campaign_id is not null
--     group by
--         ifnull(a.country_code,''),
--         ifnull(b.campaign_id,''),
--         ifnull(a.platform,0)
-- )




,user_create  as
(
        select
            ifnull(upper(country_code),'')     as country_code
            ,ifnull(campaign_id,'')            as campaign_id
            ,ifnull(platform,0)                as platform
            ,count(distinct ifnull(user_id,match_id))       new_user_count
            ,bitmap_agg(ifnull(user_id,match_id))           new_unt
        from ads.ads_wide_user_create_v3_1d
        where dt = '${date_var}'
        group by 1,2,3
)




,tmp_bs_day_report_v3_t6  as
(
select
    ifnull(t.country_code,'') as country_code,
    ifnull(t.campaign_id,'') as campaign_id,
    t.platform  as platform,
    sum(pv_cnt) as pv,
    sum(click_cnt) as button_clicks
from dwm.dwm_ad_click_ad_lp_1h t
where t.dt = '${date_var}'
group by
    ifnull(t.country_code,''),
    ifnull(t.campaign_id,''),
    t.platform
)




-- create TEMPORARY table tmp_hi_rebates_config as
-- select
--    channel_name ,
--    campaign_regex,
--    rebates ,
--    ROW_NUMBER() over(PARTITION by channel_name,campaign_regex order by effective_date desc) as rn1,
--    ROW_NUMBER() over(PARTITION by channel_name order by effective_date desc) as rn2
-- from ods.hi_rebates_config hrc
-- where  effective_date <= '${date_var}'  and expire_date > '${date_var}' and channel_name is not null and channel_name != ''
-- ;



-- ,tmp_bs_day_report_v3_t7  as
-- (
--     select
--         ifnull(country_code,'') country_code,
--         ifnull(campaign_id,'') campaign_id,
--         sum(spend) as spend,
--         -- sum(spend * (1 - coalesce(b.rebates,c.rebates,0.0))) spend_net,
--         sum(spend)  spend_net,
--         sum(clicks) as clicks,
--         sum(gross_impressions) as gross_impressions,
--         sum(impressions) as impressions,
--         max(campaign_name) as campaign_name,
--         max(update_time) as update_time
--     from dwd.dwd_ad_mg_ad_daily_report_view  a
--     -- left join tmp_hi_rebates_config b on regexp(a.campaign_name,concat('channel-',trim(b.channel_name))) = 1 and regexp(a.campaign_name,b.campaign_regex) = 1 and b.rn1 = 1
--     -- left join tmp_hi_rebates_config c on regexp(a.campaign_name,concat('channel-',trim(c.channel_name))) = 1 and c.rn2 = 1
--     where dt = '${date_var}'
--     group by ifnull(country_code,''),ifnull(campaign_id,'')
-- )




-- ,tmp_bs_day_report_v3_t8  as
-- (
--     select
--         ifnull(ham.campaign_id,'') campaign_id,
--         ifnull(hu.country_code,'') country_code,
--         count(if(ham.platform = 1, 1, null))/sum(if(ham.platform in (1,2), 1, 0)) as android_rate,
--         count(if(ham.platform = 2, 1, null))/sum(if(ham.platform in (1,2), 1, 0)) as ios_rate
--     FROM
--         (
--             select  user_id, campaign_id,  platform
--             from  dwd.dwd_ad_bs_ad_match_view
--             where  dt = '${date_var}'  and is_valid_report_v3 = 1
--         ) ham
--             left join dim.dim_user_account_view hu  on  ham.user_id = hu.user_id
--     group by
--         ifnull(ham.campaign_id,''),
--         ifnull(hu.country_code,'')
-- )





-- ,tmp_bs_day_report_v3_t9  as
-- (
-- select
--       ifnull(a.country_code,'')                              country_code,
--       ifnull(a.campaign_id,'')                               campaign_id,
--       1                                                     platform   ,
--       round(spend * ifnull(b.android_rate,0.5),10)          spend,
--       round(spend_net * ifnull(b.android_rate,0.5),10)      spend_net,
--       round(clicks * ifnull(b.android_rate,0.5))            clicks,
--       round(gross_impressions * ifnull(b.android_rate,0.5)) gross_impressions,
--       round(impressions * ifnull(b.android_rate,0.5))       impressions,
--       update_time
-- from tmp_bs_day_report_v3_t7        a
--          left join tmp_bs_day_report_v3_t8   b on ifnull(a.country_code,'') =  ifnull(b.country_code,'') and ifnull(a.campaign_id,'') = ifnull(b.campaign_id,'')

-- union all

-- select
--     ifnull(a.country_code,'') country_code,
--     ifnull(a.campaign_id,'') campaign_id,
--     2 platform,
--     round(spend * ifnull(b.ios_rate,0.5),10)     spend,
--     round(spend_net * ifnull(b.ios_rate,0.5),10)     spend_net,
--     round(clicks * ifnull(b.ios_rate,0.5))    clicks,
--     round(gross_impressions * ifnull(b.ios_rate,0.5))    gross_impressions,
--     round(impressions * ifnull(b.ios_rate,0.5))       impressions,
--     update_time
-- from tmp_bs_day_report_v3_t7        a
--          left join tmp_bs_day_report_v3_t8   b on ifnull(a.country_code,'') =  ifnull(b.country_code,'') and ifnull(a.campaign_id,'') = ifnull(b.campaign_id,'')
-- )


,tmp_bs_day_report_v3_t9  as
(
    select
        ifnull(country_code,'')                              country_code,
        ifnull(campaign_id,'')                               campaign_id,
        -- if(platform in (-1,1),1,2) platform  ,  -- -1,1表示android  -2,2表示ios
        case when platform in(-1,1) then 1
            when platform in(-2,2) then 2
            when platform is null then 0
            else platform
            end as platform,
        sum(cost_amt)          spend,
        sum(cost_net_amt)       spend_net,
        sum(click_cnt)           clicks,
        sum(gross_impress_cnt) gross_impressions,
        sum(impress_cnt)       impressions,
        max(lst_update_time)   update_time
    from dwm.dwm_ad_advert_place_cost_1d
    where dt = '${date_var}'
    group by 1,2,3
)



,tmp_bs_day_report_v3_t10  as
(
select
    ifnull(b.country_code,'') as country_code,
    ifnull(t.campaign_id,'')  as campaign_id,
    ifnull(t.platform,0)  as platform,
    count(distinct t.user_id) as subscription_refund_count,
    count(distinct if(b.dt= t.dt or c.dt is not null,t.user_id,null))  as new_user_subscription_refund_count,

    bitmap_agg(t.user_id) as refund_unt,
    bitmap_agg(if(b.dt= t.dt or c.dt is not null,t.user_id,null))  as new_refund_unt

from (
         select dt, user_id  ,campaign_id,platform,ad_match_id
         from dwm.dwm_trade_user_subscribe_1d
         where dt= '${date_var}'
             and status in (5)
     ) t
         left outer join dim.dim_user_account_view b on b.user_id = t.user_id
         left outer join
         (   select user_id,date(create_time) as dt,max(create_time)  as create_time   from
             dwd.dwd_ad_bs_ad_match_view where date(create_time)='${date_var}' and  campaign_id is not null  and campaign_id!=''  and is_valid_report_v3 = 1
             group by 1,2)
         c on c.user_id = t.user_id  and  c.dt = t.dt

    left outer join dim.dim_white_device_view d  on  d.device_code = b.device_code OR d.user_id = b.user_id

where  d.device_code is null and d.user_id is null

group by
    ifnull(b.country_code,''),
    ifnull(t.campaign_id,''),
    ifnull(t.platform,0)
)



select
    to_date('${date_var}') dt,
    COALESCE(t1.country_code,t2.country_code,t3.country_code,t4.country_code,t6.country_code,t9.country_code,t10.country_code,db.country_code,'') country_code,
    substring(COALESCE(t1.campaign_id ,t2.campaign_id ,t3.campaign_id ,t4.campaign_id ,t6.campaign_id ,t9.campaign_id ,t10.campaign_id,db.campaign_id,'') ,1,50) campaign_id,
    COALESCE(t1.platform,t2.platform,t3.platform    ,t4.platform  ,t6.platform ,t9.platform   ,t10.platform,db.platform,0)  platform,
    '' campaign_name,
    ifnull(max(t9.spend),0)                                                        spend,
    ifnull(max(t9.clicks),0)                                                       clicks,
    ifnull(max(t9.impressions),0)                                                  impressions,
    ifnull(max(t9.gross_impressions),0)                                            gross_impressions,
    ifnull(max(t6.pv),0)                                                           pv,
    ifnull(max(t6.button_clicks),0)                                                button_clicks,
    ifnull(max(t1.all_pay),0)   + ifnull(max(t2.all_ad_income),0)                  all_income,
    ifnull(max(t1.all_pay),0)                                                      all_pay,
    ifnull(max(t2.all_ad_income),0)                                                all_ad_income,
    ifnull(max(t1.new_user_pay),0)  +  ifnull(max(t2.new_ad_income),0)             new_user_income,
    ifnull(max(t1.new_user_pay),0)                                                 new_user_pay,
    ifnull(max(t2.new_ad_income),0)                                                new_ad_income,
    ifnull(max(t4.new_user_count),0)                                               new_user_count,
    ifnull(max(t1.new_user_pay_count),0)                                           new_user_pay_count,
    ifnull(max(t1.pay_user_count),0)                                               pay_user_count,
    ifnull(max(t3.active_user_count),0)                                            active_user_count,
    '2024-09-05 16:00:00'                                                          create_time,
    now()                                                                          update_time,
    null                                                                           cost_update_time,
    ifnull(max(t2.new_user_ad_count),0)                                            new_user_ad_count,
    ifnull(max(t2.user_ad_count),0)                                                user_ad_count,
    ifnull(max(t1.all_order),0)                                                    all_order,
    ifnull(max(t1.all_subscription),0)                                             all_subscription,
    ifnull(max(t1.all_subscription_net),0)                                         all_subscription_net,
    ifnull(max(t1.new_user_order),0)                                               new_user_order,
    ifnull(max(t1.new_user_subscription),0)                                        new_user_subscription,
    ifnull(max(t1.new_user_subscription_net),0)                                    new_user_subscription_net,
    ifnull(max(t1.order_user_count),0)                                             order_user_count,
    ifnull(max(t1.subscription_user_count),0)                                      subscription_user_count,
    ifnull(max(t1.new_user_order_count),0)                                         new_user_order_count,
    ifnull(max(t1.new_user_subscription_count),0)                                  new_user_subscription_count,
    ifnull(max(t1.all_pay),0) + ifnull(max(t2.all_ad_income_fix),0)                all_income_fix,
    ifnull(max(t2.all_ad_income_fix),0)                                            all_ad_income_fix,
    ifnull(max(t1.new_user_pay),0)  + ifnull(max(t2.new_ad_income_fix),0)          new_user_income_fix,
    ifnull(max(t2.new_ad_income_fix),0)                                            new_ad_income_fix,
    ifnull(max(t10.subscription_refund_count),0)                                   subscription_refund_count,
    ifnull(max(t10.new_user_subscription_refund_count),0)                          new_user_subscription_refund_count,
    ifnull(max(t9.spend_net),0)                                                    spend_net,
              bitmap_union(dau)                                                    dau,
    ifnull(max(t1.pay_net_amt),0)                                                  pay_net_amt,
    ifnull(max(t1.new_user_pay_net_amt),0)                                         ew_user_pay_net_amt,


    bitmap_union(t1.pay_unt)                                                       pay_unt,
    bitmap_union(t1.order_unt)                                                     order_unt,
    bitmap_union(t1.sub_unt)                                                       sub_unt,
    bitmap_union(t4.new_unt)                                                       new_unt,

    bitmap_union(t1.new_pay_unt)                                                   new_pay_unt,
    bitmap_union(t1.new_order_unt)                                                 new_order_unt,
    bitmap_union(t1.new_subscription_unt)                                          new_subscription_unt,

    bitmap_union(t2.ad_unt)                                                        ad_unt,
    bitmap_union(t2.new_ad_unt)                                                    new_ad_unt,

    bitmap_union(t10.refund_unt)                                                   refund_unt,
    bitmap_union(t10.new_refund_unt)                                               new_refund_unt


from      tmp_bs_day_report_v3_t1 t1
               full join tmp_bs_day_report_v3_t2 t2     on  t1.country_code = t2.country_code   and t1.campaign_id = t2.campaign_id and t1.platform = t2.platform
               full join tmp_bs_day_report_v3_t3 t3     on  t1.country_code = t3.country_code   and t1.campaign_id = t3.campaign_id and t1.platform = t3.platform
               full join user_create             t4     on  t1.country_code = t4.country_code   and t1.campaign_id = t4.campaign_id and t1.platform = t4.platform
               full join tmp_bs_day_report_v3_t6 t6     on  t1.country_code = t6.country_code   and t1.campaign_id = t6.campaign_id and t1.platform = t6.platform
               full join tmp_bs_day_report_v3_t9 t9     on  t1.country_code = t9.country_code   and t1.campaign_id = t9.campaign_id and t1.platform = t9.platform
               full join tmp_bs_day_report_v3_t10 t10   on  t1.country_code = t10.country_code  and t1.campaign_id = t10.campaign_id and t1.platform = t10.platform
               full join dau_bitmap db   on  t1.country_code = db.country_code  and t1.campaign_id = db.campaign_id and t1.platform = db.platform

group by
1,2,3,4,5
;
