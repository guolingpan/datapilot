-- 每日脚本
insert overwrite table ads.ads_bi_online_renewal_info partition(dt='${date_var}')
select md5(concat_ws('_',country_code,platform,sku_id,product_id,app_language,renewal_count)) as md5_key,
       country_code,platform,sku_id,product_id,app_language,renewal_count,bitmap_agg(b.user_id) as online_unt,
       current_timestamp() as etl_tm
from(
    select first_subscription_order_no
    from dwd.dwd_trade_subscription_user_view
    where status=1 and date(start_time)<='${date_var}' and date(end_time)>='${date_var}'
)a
join (
    select  order_no,country_code,platform,sku_id,product_id,app_language,renewal_count,user_id
    from dwd.dwd_trade_subscription_user_view
    where status in(1,2) and first_subscription =1
)b on first_subscription_order_no=order_no
group by 1,2,3,4,5,6,7;