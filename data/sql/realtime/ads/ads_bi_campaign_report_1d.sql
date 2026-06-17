
/*
CREATE TABLE ads.`ads_bi_campaign_report_1d` (
  `dt` date NOT NULL COMMENT "数据日期",
  `md5_key` varchar(65533) NOT NULL COMMENT "md5值",
  `country_code` varchar(1048576) NULL COMMENT "国家地区代码（ISO）",
  `app_language` varchar(1048576) NULL COMMENT "App 语言",
  `app_version` varchar(1048576) NULL COMMENT "应用版本",
  `platform` varchar(1048576) NULL COMMENT "平台：0其他1安卓2 iOS",
  `user_type` varchar(1048576) NULL COMMENT "新老用户",
  `campaign_id` varchar(1048576) NULL COMMENT "Campaign ID",
  `ad_match_id` varchar(1048576) NULL COMMENT "",
  `all_income_fix` decimal(38, 6) NULL COMMENT "总收入修正后(内购+订阅+广告)",
  `order_amt` decimal(38, 6) NULL COMMENT "内购收入",
  `order_net_amt` decimal(38, 6) NULL COMMENT "内购净收入",
  `subscription_amt` decimal(38, 6) NULL COMMENT "订阅收入",
  `subscription_net_amt` decimal(38, 6) NULL COMMENT "订阅净收入",
  `ad_amt_fix` decimal(38, 6) NULL COMMENT "广告总收入（修正后）",
  `new_user_order_amt` decimal(38, 6) NULL COMMENT "新用户内购收入",
  `new_user_order_net_amt` decimal(38, 6) NULL COMMENT "新用户内购净收入",
  `new_user_subscription_amt` decimal(38, 6) NULL COMMENT "新用户订阅收入",
  `new_user_subscription_net_amt` decimal(38, 6) NULL COMMENT "新用户订阅净收入",
  `new_user_income_fix` decimal(38, 6) NULL COMMENT "新用户收入（修正后）",
  `pay_unt` bitmap NULL COMMENT "充值用户数",
  `order_unt` bitmap NULL COMMENT "内购用户数",
  `sub_unt` bitmap NULL COMMENT "订阅用户数",
  `ad_unt` bitmap NULL COMMENT "广告用户数",
  `new_order_unt` bitmap NULL COMMENT "新增内购用户数",
  `new_sub_unt` bitmap NULL COMMENT "新增用订阅户数",
  `new_ad_unt` bitmap NULL COMMENT "新增广告用户数",
  `refund_unt` bitmap NULL COMMENT "退订人数",
  `new_refund_unt` bitmap NULL COMMENT "新用户退订人数",
  `active_dau` bitmap NULL COMMENT "保活",
  `dau` bitmap NULL COMMENT "交互活跃",
  `reel_play_unt` bitmap NULL COMMENT "看剧人数",
  `watch_times` bigint(20) NULL COMMENT "看剧时长",
  `episode_cnt` bigint(20) NULL COMMENT "看剧集数",
  `short_cnt` bigint(20) NULL COMMENT "看剧部数",
  `online_unt` bitmap NULL COMMENT "在期会员数",
  `pv` bigint(20) NULL COMMENT "落地页 PV",
  `button_clicks` bigint(20) NULL COMMENT "按钮点击次数",
  `clicks` decimal(38, 6) NULL COMMENT "点击量",
  `impressions` decimal(38, 6) NULL COMMENT "展示量",
  `gross_impressions` decimal(38, 6) NULL COMMENT "总展示量",
  `spend` decimal(38, 6) NULL COMMENT "总消耗",
  `spend_net` decimal(38, 6) NULL COMMENT "净消耗",
  `new_unt` bitmap NULL COMMENT "新增用户数",

  `campaign_name` varchar(65533) NULL COMMENT "Campaign 名称（原始）",
  `adset_id` varchar(65533) NULL COMMENT "广告组 ID",
  `ad_id` varchar(65533) NULL COMMENT "广告 ID",
  `optimizer_group_id` bigint(20) NULL COMMENT "优化组 ID",
  `optimizer` varchar(65533) NULL COMMENT "优化师",
  `channel` varchar(65533) NULL COMMENT "渠道（从 campaign 解析或来源表字段），如果没有就命名为自然",
  `invest` varchar(65533) NULL COMMENT "投放方式（如 w2a、a2a 等）",
  `short_play_code` varchar(65533) NULL COMMENT "短剧 ID",
  `short_play_name` varchar(65533) NULL COMMENT "短剧名",
  `short_play_name_alias` varchar(65533) NULL COMMENT "短剧名称（别名）",
  `language_name` array<varchar(255)> NULL COMMENT "短剧语言",
  `short_play_type` int(11) NULL COMMENT "1自制2解说3配音翻译4字幕翻译5版权6测试7AI翻译8自制翻译"
) ENGINE=OLAP
PRIMARY KEY(`dt`, `md5_key`)
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`md5_key`) BUCKETS 5


*/

insert overwrite ads.`ads_bi_campaign_report_1d` PARTITION(dt='${date_var}')

with pay_info as (
    select
        ifnull(a.country_code ,'other')   country_code
        ,ifnull(a.app_language,'other')   app_language
        ,ifnull(a.app_version ,'other')   app_version
        ,ifnull(a.platform    ,'other')   platform
        ,if(a.dt = b.dt,'新用户','老用户') user_type
        ,ifnull(a.campaign_id,'other')    campaign_id
        ,ifnull(a.ad_match_id,'other')    ad_match_id
        ,sum(ifnull(a.order_amt,0)) + sum(ifnull(a.subscription_amt,0)) + sum(ifnull(a.ad_amt_fix,0))     all_income_fix
        ,sum(a.order_amt)                                                                            order_amt
        ,sum(a.order_net_amt)                                                                        order_net_amt
        ,sum(a.subscription_amt)                                                                     subscription_amt
        ,sum(a.subscription_net_amt)                                                                 subscription_net_amt
        ,sum(a.ad_amt_fix)                                                                           ad_amt_fix
        ,sum(a.new_user_order_amt)                                                                   new_user_order_amt
        ,sum(a.new_user_order_net_amt)                                                               new_user_order_net_amt
        ,sum(a.new_user_subscription_amt)                                                            new_user_subscription_amt
        ,sum(a.new_user_subscription_net_amt)                                                        new_user_subscription_net_amt
        ,sum(ifnull(a.new_user_order_amt,0)) + sum(ifnull(a.new_user_subscription_amt,0)) + sum(ifnull(a.new_user_ad_amt_fix,0))   new_user_income_fix
        ,bitmap_agg(if(a.order_amt > 0 || a.subscription_amt> 0 ,a.user_id,null))                    pay_unt
        ,bitmap_agg(if(a.order_amt > 0,a.user_id,null))                                              order_unt
        ,bitmap_agg(if(a.subscription_amt > 0,a.user_id,null))                                       sub_unt
        ,bitmap_agg(if(a.ad_amt > 0,a.user_id,null))                                                 ad_unt

        ,bitmap_agg(if(a.new_user_order_amt > 0,a.user_id,null))                                     new_order_unt
        ,bitmap_agg(if(a.new_user_subscription_amt > 0,a.user_id,null))                              new_sub_unt
        ,bitmap_agg(if(a.new_user_ad_amt > 0,a.user_id,null))                                        new_ad_unt

        ,bitmap_agg(if(a.refund_subscription_amt > 0,a.user_id,null))                                refund_unt
        ,bitmap_agg(if(a.new_user_refund_subscription_amt > 0,a.user_id,null))                       new_refund_unt

    from ads.`ads_wide_user_order_subscrible_ad_1d` a
    left join dim.dim_user_account_view             b on a.user_id = b.user_id
    where a.dt =  '${date_var}'
    group by 1,2,3,4,5,6,7
)
,active_user as (
    select
        ifnull(a.country_code ,'other')   country_code
        ,ifnull(a.app_language,'other')   app_language
        ,ifnull(a.app_version ,'other')   app_version
        ,ifnull(a.platform    ,'other')   platform
        ,if(reg_days = 0,'新用户','老用户') user_type
        ,'other' campaign_id
        ,'other' ad_match_id
        ,bitmap_agg(user_id) active_dau
        ,bitmap_agg(if(event_name in  ('app_launch','app_start','interactive'), user_id,null)) dau
    from  dwm.dwm_user_wide_active_1d  a
    where dt =  '${date_var}'
    group by 1,2,3,4,5,6,7
)
,reel_play as (
    select
        ifnull(a.country_code ,'other')   country_code
        ,ifnull(a.app_language,'other')   app_language
        ,ifnull(a.app_version ,'other')   app_version
        ,ifnull(a.platform    ,'other')   platform
        ,if(reg_days = 0,'新用户','老用户') user_type
        ,'other' campaign_id
        ,'other' ad_match_id,
        bitmap_agg(user_id) reel_play_unt
    from  dwm.dwm_watch_user_reel_play_1d a
    where dt =  '${date_var}' and user_id in (
            select distinct user_id
            from  dwm.dwm_user_wide_active_1d
            where dt =  '${date_var}'
    )
    group by 1,2,3,4,5,6,7
)
,play_time_real as (
    select
        ifnull(a.country_code ,'other')   country_code
        ,ifnull(a.app_language,'other')   app_language
        ,ifnull(a.app_version ,'other')   app_version
        ,ifnull(a.platform    ,'other')   platform
        ,if(reg_days = 0,'新用户','老用户') user_type
        ,'other' campaign_id
        ,'other' ad_match_id
        ,sum(watch_times)  watch_times
        ,count(distinct concat_ws('-',user_id,short_play_code,episode))  episode_cnt
        ,count(distinct concat_ws('-',user_id,short_play_code))  short_cnt
    from  dwm.dwm_watch_user_play_time_real_1d a
    where dt =  '${date_var}'
    group by 1,2,3,4,5,6,7
)

,online_subscrible as (
    select
        ifnull(a.country_code ,'other')   country_code
        ,'other' app_language
        ,ifnull(a.app_version ,'other')   app_version
        ,ifnull(a.platform    ,'other')   platform
        ,if(a.dt = b.dt,'新用户','老用户') user_type
        ,ifnull(a.campaign_id,'other')    campaign_id
        ,ifnull(a.ad_match_id,'other')    ad_match_id
        ,bitmap_agg(a.user_id) online_unt
    from dwm.dwm_trade_user_online_subscribe_1d  a
    left join dim.dim_user_account_view      b   on a.user_id = b.user_id
    where  a.dt = '${date_var}'
    -- left join (
    --   select user_id,app_language,app_version
    --   from  dwm.dwm_user_wide_active_1d
    --   where dt =  '${date_var}'
    --   qualify row_number() over( partition by user_id,app_version order by ) = 1
    -- ) c on a.user_id = c.user_id and a.app_version = c.app_version
        group by 1,2,3,4,5,6,7
)
,click_ad_lp  as  (
    select
        ifnull(t.country_code,'other')  country_code
        ,'other'                        app_language
        ,'other'                        app_version
        ,ifnull(platform,'other')       platform
        ,'other'                        user_type
        ,ifnull(t.campaign_id,'other')  campaign_id
        ,'other'                        ad_match_id
        ,sum(pv_cnt) as pv
        ,sum(click_cnt) as button_clicks
    from dwm.dwm_ad_click_ad_lp_1h t
    where t.dt = '${date_var}'
    group by  1,2,3,4,5,6,7
)
,cost_info  as
(
    select
        ifnull(country_code,'other')     country_code
        ,ifnull(app_language,'other')    app_language
        ,'other'                         app_version
        -- ,if(platform in (-1,1),1,2)      platform
        ,case when platform in(-1,1) then 1
            when platform in(-2,2) then 2
            when platform is null then 'other'
            else platform
            end as platform
        ,'other'                         user_type
        ,ifnull(campaign_id,'other')     campaign_id
        ,'other'                         ad_match_id
        ,sum(cost_amt)                   spend
        ,sum(cost_net_amt)               spend_net
        ,sum(click_cnt)                  clicks
        ,sum(gross_impress_cnt)          gross_impressions
        ,sum(impress_cnt)                impressions
    from dwm.dwm_ad_advert_place_cost_1d
    where dt = '${date_var}'
    group by  1,2,3,4,5,6,7
)

,new_user  as (
    select
        ifnull(country_code,'other')           country_code
        ,ifnull(app_language,'other')          app_language
        ,ifnull(app_version,'other')           app_version
        ,ifnull(platform,'other')              platform
        ,'新用户'                               user_type
        ,ifnull(campaign_id,'other')           campaign_id
        ,'other'                               ad_match_id
        ,bitmap_agg(ifnull(user_id,match_id))  new_unt
    from ads.ads_wide_user_create_v3_1d
    where dt = '${date_var}'
    group by  1,2,3,4,5,6,7
)



select
    '${date_var}' dt
    ,md5(concat_ws('-',
        t.`country_code`,
        t.`app_language`,
        t.`app_version`,
        t.`platform`,
        t.`user_type`,
        t.`campaign_id`,
        t.`ad_match_id`
    )) md5_key
    ,t.*
    ,adm.campaign_name
    ,adm.adset_id
    ,adm.ad_id
    ,adm.cp_optimizer_group_id  optimizer_group_id
    ,adm.cp_optimizer           optimizer
    ,adm.cp_channel             channel
    ,adm.cp_invest              invest
    ,adm.short_play_code
    ,s.short_play_name
    ,s.short_play_name_alias
    ,s.language_name
    ,s.short_play_type
from (
    select
    coalesce(t1.country_code,t2.country_code,t3.country_code,t4.country_code,t5.country_code,t6.country_code,t7.country_code,t8.country_code,'other') country_code
    ,coalesce(t1.app_language,t2.app_language,t3.app_language,t4.app_language,t5.app_language,t6.app_language,t7.app_language,t8.app_language,'other') app_language
    ,coalesce(t1.app_version ,t2.app_version ,t3.app_version ,t4.app_version ,t5.app_version ,t6.app_version ,t7.app_version ,t8.app_version ,'other') app_version
    ,coalesce(t1.platform    ,t2.platform    ,t3.platform    ,t4.platform    ,t5.platform    ,t6.platform    ,t7.platform    ,t8.platform    ,'other') platform
    ,coalesce(t1.user_type   ,t2.user_type   ,t3.user_type   ,t4.user_type   ,t5.user_type   ,t6.user_type   ,t7.user_type   ,t8.user_type   ,'other') user_type
    ,coalesce(t1.campaign_id ,t2.campaign_id ,t3.campaign_id ,t4.campaign_id ,t5.campaign_id ,t6.campaign_id ,t7.campaign_id ,t8.campaign_id ,'other') campaign_id
    ,coalesce(t1.ad_match_id ,t2.ad_match_id ,t3.ad_match_id ,t4.ad_match_id ,t5.ad_match_id ,t6.ad_match_id ,t7.ad_match_id ,t8.ad_match_id ,'other') ad_match_id

    ,max(t1.all_income_fix)                all_income_fix
    ,max(t1.order_amt)                     order_amt
    ,max(t1.order_net_amt)                 order_net_amt
    ,max(t1.subscription_amt)              subscription_amt
    ,max(t1.subscription_net_amt)          subscription_net_amt
    ,max(t1.ad_amt_fix)                    ad_amt_fix
    ,max(t1.new_user_order_amt)            new_user_order_amt
    ,max(t1.new_user_order_net_amt)        new_user_order_net_amt
    ,max(t1.new_user_subscription_amt)     new_user_subscription_amt
    ,max(t1.new_user_subscription_net_amt) new_user_subscription_net_amt
    ,max(t1.new_user_income_fix)           new_user_income_fix
    ,bitmap_union(t1.pay_unt)              pay_unt
    ,bitmap_union(t1.order_unt)            order_unt
    ,bitmap_union(t1.sub_unt)              sub_unt
    ,bitmap_union(t1.ad_unt)               ad_unt

    ,bitmap_union(t1.new_order_unt)        new_order_unt
    ,bitmap_union(t1.new_sub_unt)          new_sub_unt
    ,bitmap_union(t1.new_ad_unt)           new_ad_unt
    ,bitmap_union(t1.refund_unt)           refund_unt
    ,bitmap_union(t1.new_refund_unt)       new_refund_unt

    ,bitmap_union(t2.active_dau)            active_dau
    ,bitmap_union(t2.dau)                   dau


    ,bitmap_union(t3.reel_play_unt)        reel_play_unt
    ,max(t4.watch_times)                   watch_times
    ,max(t4.episode_cnt)                   episode_cnt
    ,max(t4.short_cnt)                     short_cnt

    ,bitmap_union(t5.online_unt)           online_unt

    ,max(t6.pv)                            pv
    ,max(t6.button_clicks)                 button_clicks
    ,max(t7.clicks)                        clicks
    ,max(t7.impressions)                   impressions
    ,max(t7.gross_impressions)             gross_impressions
    ,max(t7.spend)                         spend
    ,max(t7.spend_net)                     spend_net

    ,bitmap_union(t8.new_unt)              new_unt

    from pay_info                 t1
    full join active_user         t2 on t1.country_code = t2.country_code and t1.app_language = t2.app_language and t1.app_version = t2.app_version and t1.platform = t2.platform and t1.user_type = t2.user_type  and t1.campaign_id = t2.campaign_id and t1.ad_match_id = t2.ad_match_id
    full join reel_play           t3 on t1.country_code = t3.country_code and t1.app_language = t3.app_language and t1.app_version = t3.app_version and t1.platform = t3.platform and t1.user_type = t3.user_type  and t1.campaign_id = t3.campaign_id and t1.ad_match_id = t3.ad_match_id
    full join play_time_real      t4 on t1.country_code = t4.country_code and t1.app_language = t4.app_language and t1.app_version = t4.app_version and t1.platform = t4.platform and t1.user_type = t4.user_type  and t1.campaign_id = t4.campaign_id and t1.ad_match_id = t4.ad_match_id
    full join online_subscrible   t5 on t1.country_code = t5.country_code and t1.app_language = t5.app_language and t1.app_version = t5.app_version and t1.platform = t5.platform and t1.user_type = t5.user_type  and t1.campaign_id = t5.campaign_id and t1.ad_match_id = t5.ad_match_id
    full join click_ad_lp         t6 on t1.country_code = t6.country_code and t1.app_language = t6.app_language and t1.app_version = t6.app_version and t1.platform = t6.platform and t1.user_type = t6.user_type  and t1.campaign_id = t6.campaign_id and t1.ad_match_id = t6.ad_match_id
    full join cost_info           t7 on t1.country_code = t7.country_code and t1.app_language = t7.app_language and t1.app_version = t7.app_version and t1.platform = t7.platform and t1.user_type = t7.user_type  and t1.campaign_id = t7.campaign_id and t1.ad_match_id = t7.ad_match_id
    full join new_user            t8 on t1.country_code = t8.country_code and t1.app_language = t8.app_language and t1.app_version = t8.app_version and t1.platform = t8.platform and t1.user_type = t8.user_type  and t1.campaign_id = t8.campaign_id and t1.ad_match_id = t8.ad_match_id
    group by 1,2,3,4,5,6,7

) t
left join dwd.dwd_ad_bs_ad_match_view adm on   t.ad_match_id     = adm.id
left join dim.dim_short_play_id_info  s   on adm.short_play_code = s.short_play_code