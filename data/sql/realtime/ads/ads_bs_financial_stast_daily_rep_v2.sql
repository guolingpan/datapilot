
INSERT overwrite ads.ads_bs_financial_stast_daily_rep_v2 PARTITION(dt='${date_var}')


select dt,max(ifnull(charge,0.00000)),sum(ifnull(charge_coins,0)),sum(ifnull(wallet_coins,0)),sum(ifnull(charge_bonus,0)),
       sum(ifnull(task_bonus,0)),sum(ifnull(wallet_bonus,0)),sum(ifnull(unlock_cost_coins,0)),sum(ifnull(wallet_cost_coins,0)),
       sum(ifnull(unlock_cost_bonus,0)),sum(ifnull(auto_expired_cost_bonus,0)),sum(ifnull(wallet_cost_bonus,0)),platform,utm_source,country_code,
       sum(ifnull(other_gain_coins,0)),sum(ifnull(other_gain_bonus,0)),sum(ifnull(other_cost_coins,0)),sum(ifnull(other_cost_bonus,0)),now(),now()
from
    (select  coalesce(t1.dt,t2.dt) as dt,
             charge,
             case when source in(3,5) and goldtype = 1 and isadd = 1 then sumbonus end as charge_coins,
             case when source = 12 and goldtype = 1 and isadd = 1 then sumbonus end as wallet_coins,
             case when source in(3,5) and goldtype = 2 and isadd = 1 then sumbonus end as charge_bonus,
             case when source in (1,2,4,7,8,9,10,13) and goldtype = 2 and isadd = 1 then sumbonus end as task_bonus,
             case when source = 12 and goldtype = 2 and isadd = 1 then sumbonus end as wallet_bonus,
             case when source = 11 and goldtype = 1 and isadd = 2 then sumbonus end as unlock_cost_coins,
             case when source = 12 and goldtype = 1 and isadd = 2 then sumbonus end as wallet_cost_coins,
             case when source = 11 and goldtype = 2 and isadd = 2 then sumbonus end as unlock_cost_bonus,
             case when source = 6 and goldtype = 2 and isadd = 2 then sumbonus end as auto_expired_cost_bonus,
             case when source = 12 and goldtype = 2 and isadd = 2 then sumbonus end as wallet_cost_bonus,
             coalesce(t1.platform,t2.platform) as platform,
             coalesce(t1.utm_source,t2.utm_source) as utm_source,
             coalesce(t1.country_code,t2.country_code) as country_code,
             case when source in(20,21,22,23,24) and goldtype = 1 and isadd = 1 then sumbonus end as other_gain_coins,
             case when source in(20,21,22,23,24) and goldtype = 2 and isadd = 1 then sumbonus end as other_gain_bonus,
             case when source in(20,21,22,23,24) and goldtype = 1 and isadd = 2 then sumbonus end as other_cost_coins,
             case when source in(20,21,22,23,24) and goldtype = 2 and isadd = 2 then sumbonus end as other_cost_bonus
     from
         (SELECT '${date_var}' as dt,
                 hbr.gold_type AS goldtype,
                 hbr.is_add AS isadd,
                 hbr.source as source,
                 SUM(hbr.bonus) AS sumbonus,
                 hu.platform as platform,
                 hu.country_code as country_code,
                 vam.utm_source as utm_source
          FROM  dwd.dwd_grant_bs_bonus_record_view hbr
          LEFT JOIN (
                  select user_id,platform ,country_code
                  from dim.dim_user_account_view
              ) hu ON hbr.user_id = hu.user_id
          LEFT JOIN (
                  select user_id,  utm_source
                  from dwd.dwd_ad_bs_ad_match_view  where is_stat_report = 1
              ) vam ON hbr.user_id = vam.user_id
          WHERE
              to_date(hours_add(hbr.create_time,8)) = '${date_var}'
          GROUP BY
              hbr.gold_type,
              hbr.is_add,
              hbr.source,
              hu.platform,
              hu.country_code,
              vam.utm_source
         ) t1
        full join  (
            select '${date_var}' as dt,
                 dim_user_account_view.country_code as country_code,
                 dim_user_account_view.platform as platform,
                 dwd_ad_bs_ad_match_view.utm_source  as utm_source,
                 sum(dollar) as charge -- 充值和订阅总金额
          from (
                   select
                    user_id,
                    pay_amt dollar
                   from dwm.dwm_trade_user_order_1d       where dt = '${date_var}'
                   union  all
                   select
                    user_id,
                    pay_amt as dollar
                   from dwm.dwm_trade_user_subscribe_1d   where dt = '${date_var}'
               ) t
                   left outer join dim.dim_user_account_view on dim_user_account_view.user_id = t.user_id
                   left outer join dwd.dwd_ad_bs_ad_match_view on dwd_ad_bs_ad_match_view.user_id = t.user_id and dwd_ad_bs_ad_match_view.is_stat_report = 1
                   left anti join dim.dim_white_device_view ON dim_white_device_view.device_code = dim_user_account_view.device_code OR dim_white_device_view.user_id = dim_user_account_view.user_id
          group by
              dim_user_account_view.platform,
              dim_user_account_view.country_code,
              dwd_ad_bs_ad_match_view.utm_source
         ) t2
         on t1.platform = t2.platform and t1.country_code = t2.country_code and t1.utm_source = t2.utm_source and t1.dt = t2.dt) t1
group by dt,platform,utm_source,country_code;
