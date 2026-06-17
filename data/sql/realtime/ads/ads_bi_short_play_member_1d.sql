

/*

CREATE TABLE ads.`ads_bi_short_play_member_1d` (
  `dt` date NOT NULL COMMENT "日期(事件时间）",
  `short_play_code` bigint(20) NOT NULL COMMENT "剧id",
  `short_play_name` varchar(500) NULL COMMENT "短剧名称",
  `short_play_name_alias` varchar(500) NULL COMMENT "短剧名称（别名）",
  `short_play_type` varchar(500) NULL COMMENT "短剧类型 1-自制剧 2-解说剧 3-配音翻译剧 ,4-字幕翻译剧，5-版权剧,6-测试剧，7-AI翻译剧，8-自制翻译剧",
  `language_name` varchar(500) NULL COMMENT "语言中文名称",
  `all_pay_user_cnt` bitmap NULL COMMENT "支付总人数",
  `pay_user_cnt` bitmap NULL COMMENT "剧内充值人数",
  `first_pay_user_cnt` bitmap NULL COMMENT "首开会员人数",
  `all_income` decimal(38, 9) NULL COMMENT "总收入($)",
  `coin_value` decimal(38, 9) NULL COMMENT "单购收入($)",
  `first_pay_amt` decimal(38, 9) NULL COMMENT "首开_会员收入($)",
  `member_value_split` decimal(38, 9) NULL COMMENT "分摊_会员收入($)",
  `reward_ad_income` decimal(38, 12) NULL COMMENT "广告收入($)",
  `all_seconds` decimal(38, 0) NULL COMMENT "总播放时长",

  `boin_amt` bigint(20) NULL COMMENT "bonus回收",
  `boin_cnt` bigint(20) NULL COMMENT "bonus次数",

  `coin_amt` bigint(20) NULL COMMENT "coins解锁"
  `coin_cnt` bigint(20) NULL COMMENT "coins解锁次数"

  `refund_coin_amt` bigint(20) NULL COMMENT "退款coin"
  `refund_coin_cnt` bigint(20) NULL COMMENT  "退款coin次数"

) ENGINE=OLAP
PRIMARY KEY(`dt`, `short_play_code`)
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(`dt`,`short_play_code`) BUCKETS 1


*/


insert overwrite  ads.ads_bi_short_play_member_1d PARTITION(dt='${date_var}')
select
'${date_var}'
,coalesce(t1.short_play_code,t2.short_play_code,t3.short_play_code,t4.short_play_code,t5.short_play_code,t6.short_play_code,0) short_play_code
,t6.short_play_name
,t6.short_play_name_alias
,t6.short_play_type
,t6.language_name
,bitmap_union(bitmap_or(ifnull(first_subscrible_user_cnt,bitmap_empty()),   ifnull(order_user_cnt,bitmap_empty()))) all_pay_user_cnt
,bitmap_union(order_user_cnt) pay_user_cnt
,bitmap_union(first_subscrible_user_cnt) first_pay_user_cnt
,ifnull(sum(coin_value),0) + ifnull(sum(first_subscrible_dollar),0) + ifnull(sum(reward_ad_income),0) + ifnull(sum(member_split),0)  all_income
,ifnull(sum(coin_value),0)                coin_value
,ifnull(sum(first_subscrible_dollar),0)   first_pay_amt
,ifnull(sum(member_split),0)              member_value_split
,ifnull(sum(reward_ad_income),0)          reward_ad_income
,ifnull(sum(seconds),0)                   all_seconds

,ifnull(sum(boin_amt),0)                  boin_amt
,ifnull(sum(boin_cnt),0)                  boin_cnt

,ifnull(sum(coin_amt),0)                  coin_amt
,ifnull(sum(coin_cnt),0)                  coin_cnt

,ifnull(sum(refund_coin_amt),0)           refund_coin_amt
,ifnull(sum(refund_coin_cnt),0)           refund_coin_cnt



from  (
    select
          '${date_var}'
          ,a.short_play_code
          ,sum(a.real_dollar)  first_subscrible_dollar
          ,bitmap_union(to_bitmap(a.user_id))  first_subscrible_user_cnt
    from  dwd.dwd_trade_subscription_user_view  a
    where a.dt = '${date_var}' and  a.first_subscription = 1 and  status in (1,2,5)
    group by 1,2
) t1
full join  (
    select
          '${date_var}'
          ,a.short_play_code
          ,sum(a.dollar)  order_dollar
          ,bitmap_union(to_bitmap(a.user_id))  order_user_cnt
    from  dwd.dwd_trade_bs_order_view  a
    where a.dt = '${date_var}' and  order_status in (2,5)
    group by 1,2
) t2 on t1.short_play_code = t2.short_play_code

full join  (
    select
       dt
       ,short_play_code
       ,sum(if(type = 'reward',ecpm,0)) reward_ad_income
    from   dwm.dwm_ad_user_ad_revenue_1d a
    where dt =  '${date_var}'
    group by 1,2
) t3 on t1.short_play_code = t3.short_play_code
full join  (

    select
    dt
    ,short_play_code
    ,sum(seconds) seconds
    ,sum(b.member_value * a.seconds/a.total_seconds)  member_split
    from (
        select
            dt
            ,user_id
            ,short_play_code
            ,sum(eff_watch_times) as seconds
            ,max(total_seconds) total_seconds
        from (
            select
            *,
            sum(eff_watch_times) over(partition by user_id) total_seconds
            from  dwm.dwm_watch_user_play_time_real_1d
            where dt =  '${date_var}'
        ) t
        group by 1,2,3
    ) a
    left join (
    select
        user_id
        ,sum(real_dollar * member_seconds/def_member_seconds)  member_value
    from  (
            select
            *
            ,case when date(start_time) = '${date_var}' then      UNIX_TIMESTAMP(date(start_time + interval 1 day)) - UNIX_TIMESTAMP(start_time)
                when date(end_time) = '${date_var}' then   UNIX_TIMESTAMP(end_time) - UNIX_TIMESTAMP(date(end_time))
                else 86400  end  member_seconds
            ,case split_part(sku_id,'.',6) when 'week'  then 7 * 24 * 3600
                                        when 'month' then 30 * 24 * 3600
                                        when 'year'  then 365 * 24 * 3600
                                        else 0 end def_member_seconds
            from  dwd.dwd_trade_subscription_user_view  a
            where date(end_time)>= '${date_var}' and date(start_time) <= '${date_var}' and status in (1,2,5) and first_subscription <> 1
        ) t
        group by user_id
    ) b on a.user_id = b.user_id
    group by 1,2

) t4 on t1.short_play_code =  t4.short_play_code

full join  (
      select
          dt
          ,short_play_code
          ,sum(if(source = 11,coin_amt,0))/100 coin_value

          ,sum(if(source = 11,boin_amt,0)) boin_amt
          ,sum(if(source = 11,boin_cnt,0)) boin_cnt

          ,sum(if(source = 11,coin_amt,0)) coin_amt
          ,sum(if(source = 11,coin_cnt,0)) coin_cnt

          ,sum(if(source = 23,coin_amt,0)) refund_coin_amt
          ,sum(if(source = 23,coin_cnt,0)) refund_coin_cnt

       from   dwm.dwm_csum_user_bonus_record_1d a
    --    left join (
    --         select user_id
    --         from ads.ads_wide_user_create_v3_1d
    --         where dt <= '${date_var}'
    --         qualify row_number()over(partition by user_id  order by dt desc ) =1
    --     ) b on a.user_id = b.user_id
       where dt =  '${date_var}' and is_add = 2
       group by 1,2
) t5 on t1.short_play_code = t5.short_play_code
full join (
            select
                short_play_code,
                short_play_name,
                short_play_name_alias,

                case short_play_type when 1 then '自制剧'
                                    when 2 then '解说剧'
                                    when 3 then '翻译剧'
                                    when 4 then '字幕剧'
                                    when 5 then '版权剧'
                                    when 6 then '测试剧'
                                    when 7 then 'AI翻译剧'
                                    when 8 then '自制字幕翻译剧'
                                    when 9 then '自制配音翻译剧'
                                    when 11 then 'AI-配音漫'
                                    when 12 then 'AI-字幕漫'
                                    else '' end short_play_type,
                array_join(language_name,',')  language_name
            from  dim.dim_short_play_id_info
) t6 on t1.short_play_code = t6.short_play_code
     or t2.short_play_code = t6.short_play_code
     or t3.short_play_code = t6.short_play_code
     or t4.short_play_code = t6.short_play_code
     or t5.short_play_code = t6.short_play_code
-- where coalesce(t1.short_play_code,t2.short_play_code,t3.short_play_code,t4.short_play_code,t5.short_play_code,t6.short_play_code,0) <> 0
group by 1,2,3,4,5,6