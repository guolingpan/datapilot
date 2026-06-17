insert overwrite ads.ads_cms_material_designer_info_v5 partition (dt='${date_var}')
with match_pay as (
    select adm.dt,adm.ad_id,count(distinct adm.user_id) as pay_unt,count(1) as pay_cnt
    from(-- 具体匹配
        select dt,id, user_id,ad_id, create_time, create_time2
        from(
            select dt,id, user_id,ad_id, create_time,lead(create_time,1,'9999-12-31 23:59:59') over(partition by user_id order by create_time)  create_time2
            from dwd.dwd_ad_bs_ad_match_view
            where dt='${date_var}' and is_valid_report_v5 = 1 and trim(campaign_id) <>  ''
        ) t
    ) adm
    join (
        select dt,1 as type,user_id,dollar as pay_amt,pay_time
        from dwd.dwd_trade_bs_order_view
        where dt='${date_var}' and order_status in(2,5)
        union all
        select dt,2 as type,user_id,real_dollar as pay_amt,create_time
        from dwd.dwd_trade_subscription_user_view
        where dt='${date_var}' and status in(1,2,5) and first_subscription=1
    ) pay on adm.dt=pay.dt and adm.user_id = pay.user_id and adm.create_time<=pay.pay_time and adm.create_time2>pay.pay_time
    group by 1,2
)
select a.start_time_day as dt,
       a.id,
       case when a.ad_channel=1 then 'tt'
            when a.ad_channel=2 then 'fb'
            else 'other' end as ad_channel,
       a.material_id,
       c.producer,
       d.des_group_id,
       c.short_play_id,
       a.spend,
       a.impressions,
       a.clicks,
       a.conversion,
       match_pay.pay_cnt as pay_cnt,
       match_pay.pay_unt as pay_unt,
       now() as etl_tm
from dwd.dwd_ad_mg_material_daily_report_view a
left join dim.dim_mg_material_view c on a.material_id=c.id
left join dim.dim_mg_optimizer_view d on d.del_flag=0 and c.producer=d.optimizer_short_name and optimizer_short_name!=''
     and optimizer_short_name is not null
left join match_pay on a.start_time_day=match_pay.dt and a.ad_id=match_pay.ad_id
where start_time_day='${date_var}';