insert overwrite ads.ads_interface_short_play_data_1d partition(stat_date='${date_var}')
with ad_advert as (-- 投放
    select '${date_var}' as dt,ifnull(b.short_play_code,-99) as short_play_code,
            count(distinct a.dt) as                        continuous_launch_days,
            -- count(a.campaign_id,null) as    total_ad_plan_quantity,
            count(distinct if(dt='${date_var}',a.campaign_id,null)) as    ad_plan_quantity
    from dwm.dwm_ad_advert_place_cost_1d a
    left join dim.dim_mg_campaign_info_view b on ifnull(a.campaign_id,'')=ifnull(b.campaign_id,'')
    where a.dt<='${date_var}'
    group by 1,2
),material as (-- 素材
    select date(a.start_time_day) as dt,ifnull(sp.short_play_code,-99) as short_play_code,
           bitmap_agg(a.material_id) as material_quantity
    from dwd.dwd_ad_mg_material_daily_report_view a
    left join dim.dim_mg_material_view c on a.material_id=c.id
    left join dim.dim_short_play_id_info sp on c.short_play_id=sp.short_play_id
    where start_time_day='${date_var}'
    group by 1,2
),reel_play as (-- 观看
    select rp.dt, ifnull(rp.short_play_code,-99) as short_play_code,
           bitmap_agg(rp.user_id) as viewer_count,
           bitmap_agg(if(episode=sp.total_episodes,user_id,null)) as last_ep_play_unt
    from dwm.dwm_watch_user_reel_play_1d rp
    left join dim.dim_short_play_id_info sp on rp.short_play_code=sp.short_play_code
    where dt = '${date_var}'
    group by 1,2
),recharge_show as (-- 付费墙
    select dt, ifnull(short_play_code,-99) as short_play_code, bitmap_agg(user_id) as paywall_count
    from dwm.dwm_trade_user_recharge_show_1d
    where dt = '${date_var}' and event_name='recharge_show'
    group by 1,2
),ad_match as (-- 归因用户
    select dt,ifnull(cp_short_play_code,-99) as short_play_code,bitmap_agg(user_id) as match_unt
    from dwd.dwd_ad_bs_ad_match_view
    where dt='${date_var}'  and is_valid_report_v3 = 1 -- 注意条件，v3的规则
        and  campaign_id is not null and campaign_id !=''
    group by 1,2
),pay1 as (
    select dt,ifnull(short_play_code,-99) as short_play_code,
           sum(ifnull(iap_amt,0)+ifnull(sub_amt,0)) as pay_amt,
           sum(ifnull(iap_pay_cnt,0)+ifnull(sub_pay_cnt,0)) as pay_cnt,
           bitmap_union(bitmap_andnot(bitmap_or(ifnull(iap_pay_unt,to_bitmap(0)),ifnull(sub_pay_unt,to_bitmap(0))),to_bitmap(0))) as pay_unt,
           sum(cost_amt) as cost_amt
    from ads.ads_wide_short_play_base_data_1d
    where dt='${date_var}' and user_type=1
    group by 1,2
),pay2 as (
    select dt,ifnull(short_play_code,-99) as short_play_code,bitmap_agg(user_id) as repeat_paying_uv
    from(
        select a.dt,e.short_play_code,a.user_id,sum(pay_cnt) as pay_cnt
        from (
          -- --------------内购 + 订阅的数据 合并一起
            select  dt,user_id,pay_amt as dollar, if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,pay_cnt,
            order_status as status ,1 as tps -- 内购充值
            from  dwm.dwm_trade_user_order_1d
            where dt= '${date_var}' and order_status in (2,5)
            union all
            select dt,user_id,pay_amt as dollar, if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,pay_cnt,
            status ,2 as tps -- 订阅
            from  dwm.dwm_trade_user_subscribe_1d
            where dt = '${date_var}' and status in (1,2,5)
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
    group by 1,2
),new_user_pay as(
    select a.dt,ifnull(e.short_play_code,-99) as short_play_code,sum(dollar) as new_user_amt,bitmap_agg(user_id) as new_user_pay_unt
    from (
      -- --------------内购 + 订阅的数据 合并一起
        select  dt,user_id,pay_amt as dollar, if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,pay_cnt,
        order_status as status ,1 as tps -- 内购充值
        from  dwm.dwm_trade_user_order_1d
        where dt= '${date_var}' and order_status in (2,5)
        union all
        select dt,user_id,pay_amt as dollar, if(not campaign_id  LIKE '%{{campaign.id}}%',campaign_id,null) campaign_id,pay_cnt,
        status ,2 as tps -- 订阅
        from  dwm.dwm_trade_user_subscribe_1d
        where dt = '${date_var}' and status in (1,2,5)
    )  a
    join  (
        select dt,match_id
        from ads.ads_wide_user_create_v3_1d
        where dt='${date_var}'
    ) b on a.dt=b.dt and a.user_id=b.match_id
    left join -- 获取归因信息 ---------------
        dim.dim_mg_campaign_info_view e on a.campaign_id=e.campaign_id
    where a.campaign_id is not null
    group by 1,2
)
select t1.dt as stat_date,
       t1.short_play_code as drama_id,
       sp.short_play_name,
       sp.release_time as first_launch_time,
       t1.continuous_launch_days,
       dc.config_value as paid_checkpoint_chapter_info,
       round(t1.pay_amt,2) as recharge_amount,
       round(t1.cost_amt,2) as launch_consumption,
       t1.pay_cnt as recharge_order_count,
       t1.pay_unt as paying_users_count,
       t1.viewer_count,
       t1.last_ep_play_unt,
       t1.repeat_paying_uv,
       t1.paywall_count,
       round(bitmap_count(t1.paywall_count)/bitmap_count(t1.viewer_count),2) as paywall_rate,
       round(bitmap_count(t1.pay_unt)/bitmap_count(t1.viewer_count),2) as recharge_rate,
       round(t1.pay_amt/bitmap_count(t1.viewer_count),2) as arpu,
       round(t1.pay_amt/bitmap_count(t1.pay_unt),2) as arppu,
       round(bitmap_count(t1.last_ep_play_unt)/bitmap_count(t1.viewer_count),2) as chapter_completion_rate,
       1-round(bitmap_count(t1.last_ep_play_unt)/bitmap_count(t1.viewer_count),2) as chapter_bounce_rate,
       t1.material_quantity,
       t1.ad_plan_quantity,
       round(t1.new_amt,2) as new_amt,
       t1.new_user_pay_unt,
       t1.match_unt,
       round(t1.new_amt/t1.cost_amt,2) as roi,
       round(t1.cost_amt/bitmap_count(match_unt),2) as cpi,
       round(t1.cost_amt/bitmap_count(new_user_pay_unt),2) as paid_cpa,
       now() as etl_tm
from(
    select date(coalesce(pay1.dt,pay2.dt,ad_advert.dt,material.dt,reel_play.dt,recharge_show.dt,ad_match.dt,new_user_pay.dt)) as dt,
           coalesce(pay1.short_play_code,pay2.short_play_code,ad_advert.short_play_code,material.short_play_code,reel_play.short_play_code,
               recharge_show.short_play_code,ad_match.short_play_code,new_user_pay.short_play_code) as short_play_code,
           max(ad_advert.continuous_launch_days) as continuous_launch_days,
           sum(pay1.pay_amt) as pay_amt,
           sum(pay1.cost_amt) as cost_amt,
           sum(pay1.pay_cnt) as pay_cnt,
           bitmap_union(pay1.pay_unt) as pay_unt,
           bitmap_union(reel_play.viewer_count) as viewer_count,
           bitmap_union(pay2.repeat_paying_uv) as repeat_paying_uv,
           bitmap_union(recharge_show.paywall_count) as paywall_count,
           bitmap_union(reel_play.last_ep_play_unt) as last_ep_play_unt,
           bitmap_union(material.material_quantity) as material_quantity,
           sum(ad_advert.ad_plan_quantity) as ad_plan_quantity,
           sum(new_user_pay.new_user_amt) as new_amt,
           bitmap_union(new_user_pay.new_user_pay_unt) as new_user_pay_unt,
           bitmap_union(ad_match.match_unt) as match_unt
    from pay1
    full join pay2 on pay1.dt=pay2.dt and pay1.short_play_code=pay2.short_play_code
    full join ad_advert on pay1.dt=ad_advert.dt and pay1.short_play_code=ad_advert.short_play_code
    full join material on pay1.dt=material.dt and pay1.short_play_code=material.short_play_code
    full join reel_play on pay1.dt=reel_play.dt and pay1.short_play_code=reel_play.short_play_code
    full join recharge_show on pay1.dt=recharge_show.dt and pay1.short_play_code=recharge_show.short_play_code
    full join ad_match on pay1.dt=ad_match.dt and pay1.short_play_code=ad_match.short_play_code
    full join new_user_pay on pay1.dt=new_user_pay.dt and pay1.short_play_code=new_user_pay.short_play_code
    group by 1,2
)t1
left join dim.dim_short_play_id_info sp on t1.short_play_code=sp.short_play_code
left join dim.dim_default_config_view dc on dc.config_type='lock_begin';