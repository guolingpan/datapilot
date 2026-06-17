insert overwrite dwm.dwm_trade_user_subscribe_1d -- partition(${common_var})
select dt,
       user_id,
       md5(concat_ws('_',product_id,platform,country_code,source,status,first_subscription,app_version,app_language,campaign_id,campaign_id_v5,
           ad_match_id,ad_match_id_v5,short_play_id,short_play_code,episode,duration)) as md5_key,
       product_id,platform,country_code,source,status,first_subscription,app_version,app_language,campaign_id,campaign_id_v5,ad_match_id,ad_match_id_v5,short_play_id,short_play_code,
       episode,duration,reg_tm,reg_days,reg_device_id,reg_country_code,reg_platform,fst_unlock_sp_id,
       subscribe_cnt,subscribe_amt,subscribe_net_amt,fst_tm,lst_tm,now() as elt_tm
from(
    select date(a.create_time) as dt,a.user_id,a.product_id,a.platform,a.country_code,a.source,a.status,
           a.first_subscription,a.app_version,a.app_language,a.campaign_id,a.campaign_id_v5,a.ad_match_id,a.ad_match_id_v5,a.short_play_id,a.short_play_code,a.episode,
           ifnull(b.duration,-99) as duration,c.create_time as reg_tm,datediff(a.create_time,c.create_time) as reg_days,
           c.device_id as reg_device_id,
           c.country_code as reg_country_code,
           c.platform as reg_platform,
           c.short_play_id as fst_unlock_sp_id,
           count(order_no) as subscribe_cnt,
           sum(real_dollar) as subscribe_amt,
           sum(real_dollar_net) as  subscribe_net_amt,
           min(pay_time) as fst_tm,
           max(pay_time) as lst_tm
    from dwd.dwd_trade_subscription_user_view a
    left join dim.dim_sub_product_info_view b
        on a.product_id=b.product_id
    left join dim.dim_user_account_view c on a.user_id=c.user_id
    -- where a.create_time>=date_sub('${date_var}',interval 30 day ) and a.create_time<date_add('${date_var}',interval 1 day )
    group by 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24
)t1;