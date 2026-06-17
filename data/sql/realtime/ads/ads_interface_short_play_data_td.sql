insert overwrite ads.ads_interface_short_play_data_td partition(stat_date='${date_var}')
with pay2 as (
    select ifnull(short_play_code,-99) as short_play_code,bitmap_agg(user_id) as repeat_paying_uv
    from(
        select a.dt,e.short_play_code,a.user_id,sum(pay_cnt) as pay_cnt
        from (
          -- --------------内购 + 订阅的数据 合并一起
            select  dt,user_id,pay_amt as dollar, if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,pay_cnt,
            order_status as status ,1 as tps -- 内购充值
            from  dwm.dwm_trade_user_order_1d
            where dt<= '${date_var}' and order_status in (2,5)
            union all
            select dt,user_id,pay_amt as dollar, if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,pay_cnt,
            status ,2 as tps -- 订阅
            from  dwm.dwm_trade_user_subscribe_1d
            where dt<= '${date_var}' and status in (1,2,5)
        )  a
        left join dim.dim_user_account_view b on a.user_id=b.user_id
        left join -- 获取归因信息 ---------------
            dim.dim_mg_campaign_info_view e
                on a.campaign_id=e.campaign_id
        left  join dim.dim_white_device_view d on (d.device_code = b.device_code   or   d.user_id = b.user_id)
        where d.device_code is null  and  d.user_id is null
        group by 1,2,3
    )t1
    where pay_cnt>=2
    group by 1
),base as (-- 还没到时间的要赋值0
    select short_play_code,
           sum(if(pay_days<=0,pay_amt,0)) as l0,
           sum(if(pay_days<=3 and datediff('${date_var}',dt)>=3,pay_amt,0)) as l3,
           sum(if(pay_days<=7 and datediff('${date_var}',dt)>=7,pay_amt,0)) as l7,
           sum(if(pay_days<=14 and datediff('${date_var}',dt)>=14,pay_amt,0)) as l14,
           sum(if(pay_days<=30 and datediff('${date_var}',dt)>=30,pay_amt,0)) as l30
    from(
        select b.dt,ifnull(e.short_play_code,-99) as short_play_code,datediff(a.dt,b.dt) as pay_days,sum(dollar) as pay_amt
        from (
          -- --------------内购 + 订阅的数据 合并一起
            select  dt,user_id,pay_amt as dollar, if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,pay_cnt,
            order_status as status ,1 as tps -- 内购充值
            from  dwm.dwm_trade_user_order_1d
            where dt<='${date_var}' and order_status in (2,5)
            union all
            select dt,user_id,pay_amt as dollar, if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,pay_cnt,
            status ,2 as tps -- 订阅
            from  dwm.dwm_trade_user_subscribe_1d
            where dt<='${date_var}' and status in (1,2,5)
        )  a
        join (
            select dt,match_id,
                   lead(dt,1,'9999-12-31') over(partition by match_id order by dt) as lead_dt
            from ads.ads_wide_user_create_v3_1d
            where dt<='${date_var}' and match_id is not null
        )b on a.user_id=b.match_id and a.dt>=b.dt and a.dt<b.lead_dt
        left join -- 获取归因信息 ---------------
            dim.dim_mg_campaign_info_view e on a.campaign_id=e.campaign_id
        where a.campaign_id is not null
        group by 1,2,3
    )t1
    group by 1
)
select '${date_var}' as stat_date,
       ifnull(main.drama_id,-99) as drama_id,
       ifnull(sp.short_play_name,'无') as drama_name,
       ifnull(sp.release_time,'9999-12-31 23:59:59') as first_launch_time,
       ifnull(main.continuous_launch_days,0) as continuous_launch_days,
       ifnull(dc.config_value,0) as paid_checkpoint_chapter_info,
       ifnull(main.recharge_amount,0) as recharge_amount,
       ifnull(main.launch_consumption,0) as launch_consumption,
       ifnull(round(bitmap_count(main.last_ep_play_unt)/bitmap_count(main.viewer_count),2),0) as chapter_completion_rate,
       ifnull(1-round(bitmap_count(main.last_ep_play_unt)/bitmap_count(main.viewer_count),2),0) as chapter_bounce_rate,
       ifnull(main.recharge_order_count,0) as recharge_order_count,
       bitmap_count(main.paying_users_count) as paying_users_count,
       bitmap_count(main.viewer_count) as viewer_count,
       bitmap_count(pay2.repeat_paying_uv) as repeat_paying_uv,
       bitmap_count(main.paywall_count) as paywall_count,
       ifnull(round(bitmap_count(main.paywall_count)/bitmap_count(main.viewer_count),2),0) as paywall_rate,
       ifnull(round(bitmap_count(main.paying_users_count)/bitmap_count(main.viewer_count),2),0) as recharge_rate,
       ifnull(round(main.recharge_amount/bitmap_count(main.viewer_count),2),0) as arpu,
       ifnull(round(main.recharge_amount/bitmap_count(main.paying_users_count),2),0) as arppu,
       ifnull(round(main.launch_consumption/bitmap_count(main.match_unt),2),0) as cpi,
       ifnull(round(main.launch_consumption/bitmap_count(main.new_user_pay_unt),2),0) as paid_cpa,
       ifnull(round(base.l0/main.launch_consumption,2),0) as roi0,
       ifnull(round(base.l3/main.launch_consumption3,2),0) as roi3,
       ifnull(round(base.l7/main.launch_consumption7,2),0) as roi7,
       ifnull(round(base.l14/main.launch_consumption14,2),0) as roi14,
       ifnull(round(base.l30/main.launch_consumption30,2),0) as roi30,
       now() as etl_tm
from(
    select drama_id,
           max(continuous_launch_days) as continuous_launch_days,
           sum(recharge_amount) as recharge_amount,
           sum(launch_consumption) as  launch_consumption,
           sum(recharge_order_count) as recharge_order_count,
           bitmap_union(paying_users_count) as paying_users_count,
           bitmap_union(viewer_count) as viewer_count,
           bitmap_union(last_ep_play_unt) as last_ep_play_unt,
           bitmap_union(paywall_count) as paywall_count,
           bitmap_union(material_quantity) as material_quantity,
           sum(new_amt) as new_amt,
           bitmap_union(new_user_pay_unt) as new_user_pay_unt,
           bitmap_union(match_unt) as match_unt,
           -- 各自要计算的归因用户数
           sum(if(datediff('${date_var}',stat_date)>=3,launch_consumption,0)) as launch_consumption3,
           sum(if(datediff('${date_var}',stat_date)>=7,launch_consumption,0)) as launch_consumption7,
           sum(if(datediff('${date_var}',stat_date)>=14,launch_consumption,0)) as launch_consumption14,
           sum(if(datediff('${date_var}',stat_date)>=30,launch_consumption,0)) as launch_consumption30
    from ads.ads_interface_short_play_data_1d
    where stat_date<='${date_var}'
    group by 1
)main
left join pay2 on main.drama_id=pay2.short_play_code
left join dim.dim_short_play_id_info sp on main.drama_id=sp.short_play_code
left join base on main.drama_id=base.short_play_code
left join dim.dim_default_config_view dc on dc.config_type='lock_begin';