
/*

CREATE TABLE `ads_bs_day_report_v5` (
  `dt` date NOT NULL COMMENT "日期",
  `country_code` varchar(10) NOT NULL COMMENT "投放国家",
  `campaign_id_v5` varchar(100) NOT NULL COMMENT "v5推广系列Id",
  `platform` bigint(20) NOT NULL COMMENT "平台 1-安卓 2-ios",
  `campaign_name_v5` varchar(65533) NOT NULL COMMENT "v5推广系列名称",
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
PRIMARY KEY(`dt`, `country_code`, `campaign_id_v5`, `platform`)
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`, `country_code`, `campaign_id_v5`, `platform`) BUCKETS 5



*/



insert overwrite ads.ads_bs_day_report_v5 PARTITION(dt='${date_var}')

with pay_info as (

        select
         ifnull(b.country_code,'')     as country_code
        ,ifnull(a.campaign_id_v5,'')  as campaign_id_v5
        ,ifnull(a.platform,0)         as platform
        ,ifnull(sum(order_amt),0) +  ifnull(sum(subscription_amt),0)    all_pay
        ,ifnull(sum(order_amt),0)                                       all_order
        ,ifnull(sum(subscription_amt),0)                                all_subscription

        ,ifnull(sum(new_user_order_amt),0) +  ifnull(sum(new_user_subscription_amt),0)    new_user_pay
        ,ifnull(sum(new_user_order_amt),0)                                                new_user_order
        ,ifnull(sum(new_user_subscription_amt),0)                                         new_user_subscription

        ,count(distinct if(order_cnt > 0 or subscription_cnt > 0,a.user_id,null))                pay_user_count
        ,count(distinct if(order_cnt > 0 ,a.user_id,null))                                           order_user_count
        ,count(distinct if(subscription_cnt > 0,a.user_id,null))                                 subscription_user_count

        ,count(distinct if(new_user_order_cnt > 0 or new_user_subscription_cnt > 0,a.user_id,null))    new_user_pay_count
        ,count(distinct if(new_user_order_cnt > 0 ,a.user_id,null))                                   new_user_order_count
        ,count(distinct if(new_user_subscription_cnt > 0,a.user_id,null))                             new_user_subscription_count

        ,sum(subscription_net_amt)                                                        all_subscription_net
        ,sum(new_user_subscription_net_amt)                                               new_user_subscription_net

        ,sum(order_net_amt)                                                               pay_net_amt
        ,sum(new_user_order_net_amt)                                                      new_user_pay_net_amt

        ,bitmap_agg(if(order_cnt > 0 or subscription_cnt > 0,a.user_id,null))                as pay_unt
        ,bitmap_agg(if(order_cnt > 0,a.user_id,null))                                        as order_unt
        ,bitmap_agg(if(subscription_cnt > 0 ,a.user_id,null))                                as sub_unt
        ,bitmap_agg(if(new_user_order_cnt > 0 or new_user_subscription_cnt > 0,a.user_id,null))  as new_pay_unt
        ,bitmap_agg(if(new_user_order_cnt > 0 ,a.user_id,null))                                 as new_order_unt
        ,bitmap_agg(if(new_user_subscription_cnt > 0,a.user_id,null))                           as new_subscription_unt

        ,sum(ad_amt)               all_ad_income
        ,sum(ad_amt_fix)           all_ad_income_fix
        ,count(distinct if(ad_cnt > 0,a.user_id,null))           user_ad_count

        ,sum(new_user_ad_amt)               new_ad_income
        ,sum(new_user_ad_amt_fix)           new_ad_income_fix
        ,count(distinct if(new_user_ad_cnt > 0,a.user_id,null))           new_user_ad_count

        ,bitmap_agg(if(ad_cnt > 0,a.user_id,null)) as ad_unt
        ,bitmap_agg(if(new_user_ad_cnt > 0,a.user_id,null)) as new_ad_unt

        ,count(distinct if(refund_subscription_cnt     > 0,a.user_id,null))  subscription_refund_count
        ,count(distinct if(new_user_refund_subscription_cnt > 0,a.user_id,null))  new_user_subscription_refund_count

        ,bitmap_agg(if(refund_subscription_cnt     > 0,a.user_id,null))  refund_unt
        ,bitmap_agg(if(new_user_refund_subscription_cnt > 0,a.user_id,null))  new_refund_unt



        ,sum(all_income_amt)            all_income
        ,sum(new_user_all_income_amt)   new_user_income

        ,sum(all_income_fix_amt)        all_income_fix
        ,sum(new_user_all_income_fix)   new_user_income_fix

        from ads.ads_wide_user_order_subscrible_ad_v5_1d  a 
        left outer join dim.dim_user_account_view         b on b.user_id = a.user_id
        where a.dt =  '${date_var}'
        group by 1,2,3

)


,active as
(
    select
     ifnull(a.country_code,'')     as country_code
    ,COALESCE(d.campaign_id,c.campaign_id)   `campaign_id_v5`
    ,ifnull(a.platform,0)         as platform
    ,count(distinct a.user_id)  as active_user_count
    ,bitmap_agg(a.user_id) as dau
    from (
        select  *
        from dwm.dwm_user_wide_active_1d
        where  dt = to_date('${date_var}')
    )  a
    left join dim.dim_user_account_view b  on a.user_id = b.user_id
    left join  (
        select
            id,user_id,campaign_id,short_play_code as  short_play_id
        from dwd.dwd_ad_bs_ad_match_view
        where   is_match = 1
        qualify row_number() over(partition by user_id,short_play_code  order by create_time desc ) = 1
    ) c  on b.user_id = c.user_id
    left join (
        select
            id,user_id,campaign_id,short_play_code as  short_play_id
        from dwd.dwd_ad_bs_ad_match_view
        where dt > to_date('${date_var}' - interval 7 day)  and is_match=1 and is_valid_report_v5 =1
        qualify row_number() over(partition by user_id,short_play_code  order by create_time desc ) = 1
    ) d on c.user_id = d.user_id and c.short_play_id = d.short_play_id
    group by 1,2,3
)


,user_create  as
(
        select
            ifnull(upper(country_code),'')     as country_code
            ,ifnull(campaign_id_v5,'')  as campaign_id_v5
            ,ifnull(platform,0)         as platform
            ,count(distinct ifnull(user_id,match_id))       new_user_count
            ,bitmap_agg(ifnull(user_id,match_id))           new_unt
        from ads.ads_wide_user_create_v5_1d
        where dt = '${date_var}'
        group by 1,2,3
)

,ad_click  as
(
    select
        ifnull(t.country_code,'') as country_code
        ,ifnull(t.campaign_id,'')  as campaign_id_v5
        ,ifnull(t.platform,0)      as platform
        ,sum(pv_cnt) as pv
        ,sum(click_cnt) as button_clicks
    from dwm.dwm_ad_click_ad_lp_1h t
    where t.dt = '${date_var}'
    group by 1,2,3
)

,cost  as
(
    select
        ifnull(country_code,'')                              country_code,
        ifnull(campaign_id,'')                               campaign_id_v5,
        -- if(platform in (-1,1),1,2)                           platform  ,  -- -1,1表示android  -2,2表示ios
        case when platform in(-1,1) then 1
            when platform in(-2,2) then 2
            when platform is null then 0
            else platform
            end as platform,
        sum(cost_amt)                                        spend,
        sum(cost_net_amt)                                    spend_net,
        sum(click_cnt)                                       clicks,
        sum(gross_impress_cnt)                               gross_impressions,
        sum(impress_cnt)                                     impressions,
        max(lst_update_time)                                 update_time
    from dwm.dwm_ad_advert_place_cost_v5_1d
    where dt = '${date_var}'
    group by 1,2,3
)

select
    to_date('${date_var}') dt,
    COALESCE(t1.country_code,t3.country_code,t4.country_code,t6.country_code,t9.country_code,'') country_code,
    substring(COALESCE(t1.campaign_id_v5,t3.campaign_id_v5 ,t4.campaign_id_v5 ,t6.campaign_id_v5 ,t9.campaign_id_v5,'') ,1,50) campaign_id,
    COALESCE(t1.platform,t3.platform    ,t4.platform      ,t6.platform ,t9.platform,0)  platform,
    '' campaign_name,
    ifnull(max(t9.spend),0)                                                        spend,
    ifnull(max(t9.clicks),0)                                                       clicks,
    ifnull(max(t9.impressions),0)                                                  impressions,
    ifnull(max(t9.gross_impressions),0)                                            gross_impressions,
    ifnull(max(t6.pv),0)                                                           pv,
    ifnull(max(t6.button_clicks),0)                                                button_clicks,
    ifnull(max(t1.all_income),0)                                                   all_income,
    ifnull(max(t1.all_pay),0)                                                      all_pay,
    ifnull(max(t1.all_ad_income),0)                                                all_ad_income,
    ifnull(max(t1.new_user_income),0)                                              new_user_income,
    ifnull(max(t1.new_user_pay),0)                                                 new_user_pay,
    ifnull(max(t1.new_ad_income),0)                                                new_ad_income,
    ifnull(max(t4.new_user_count),0)                                               new_user_count,
    ifnull(max(t1.new_user_pay_count),0)                                           new_user_pay_count,
    ifnull(max(t1.pay_user_count),0)                                               pay_user_count,
    ifnull(max(t3.active_user_count),0)                                            active_user_count,
    '2024-09-05 16:00:00'                                                          create_time,
    now()                                                                          update_time,
    null                                                                           cost_update_time,
    ifnull(max(t1.new_user_ad_count),0)                                            new_user_ad_count,
    ifnull(max(t1.user_ad_count),0)                                                user_ad_count,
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
    ifnull(max(t1.all_income_fix),0)                                               all_income_fix,
    ifnull(max(t1.all_ad_income_fix),0)                                            all_ad_income_fix,
    ifnull(max(t1.new_user_income_fix),0)                                          new_user_income_fix,
    ifnull(max(t1.new_ad_income_fix),0)                                            new_ad_income_fix,
    ifnull(max(t1.subscription_refund_count),0)                                   subscription_refund_count,
    ifnull(max(t1.new_user_subscription_refund_count),0)                          new_user_subscription_refund_count,
    ifnull(max(t9.spend_net),0)                                                    spend_net,
    bitmap_union(dau)                                                              dau,
    ifnull(max(t1.pay_net_amt),0)                                                  pay_net_amt,
    ifnull(max(t1.new_user_pay_net_amt),0)                                         ew_user_pay_net_amt,


    bitmap_union(t1.pay_unt)                                                       pay_unt,
    bitmap_union(t1.order_unt)                                                     order_unt,
    bitmap_union(t1.sub_unt)                                                       sub_unt,
    bitmap_union(t4.new_unt)                                                       new_unt,

    bitmap_union(t1.new_pay_unt)                                                   new_pay_unt,
    bitmap_union(t1.new_order_unt)                                                 new_order_unt,
    bitmap_union(t1.new_subscription_unt)                                          new_subscription_unt,

    bitmap_union(t1.ad_unt)                                                        ad_unt,
    bitmap_union(t1.new_ad_unt)                                                    new_ad_unt,

    bitmap_union(t1.refund_unt)                                                   refund_unt,
    bitmap_union(t1.new_refund_unt)                                               new_refund_unt


from      pay_info        t1
full join active          t3     on  t1.country_code = t3.country_code   and t1.campaign_id_v5 = t3.campaign_id_v5 and t1.platform = t3.platform
full join user_create     t4     on  t1.country_code = t4.country_code   and t1.campaign_id_v5 = t4.campaign_id_v5 and t1.platform = t4.platform
full join ad_click        t6     on  t1.country_code = t6.country_code   and t1.campaign_id_v5 = t6.campaign_id_v5 and t1.platform = t6.platform
full join cost            t9     on  t1.country_code = t9.country_code   and t1.campaign_id_v5 = t9.campaign_id_v5 and t1.platform = t9.platform
group by
1,2,3,4,5
;
