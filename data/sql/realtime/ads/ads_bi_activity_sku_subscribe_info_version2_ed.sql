insert overwrite ads.ads_bi_activity_sku_subscribe_info_version2_ed
with pay as (
    select dt,
           ifnull(activity_id,'') as activity_id,
           ifnull(activity_name,'') as activity_name,
           ifnull(country_code,'') as country_code,
           ifnull(app_language,'') as app_language,
           ifnull(platform,'') as platform,
           ifnull(app_version,'') as app_version,
           ifnull(sku_id,'') as sku_id,
           ifnull(product_id,'') as product_id,
           ifnull(product_name,'') as product_name,
           user_id,
           order_no,
           first_subscription,
           first_subscription_order_no,
           pay_amt
    from dws.dws_trade_user_first_activity_1d
    where dt<='${date_var}' and type=2
)
select pay_dt as dt,
       md5(concat_ws('_',activity_id,activity_name,country_code,app_language,platform,app_version,sku_id,
           product_id,product_name)) as md5_key,
       activity_id,activity_name,country_code,app_language,platform,app_version,sku_id,product_id,product_name,
       bitmap_agg(user_id) as pay_unt,
       sum(pay_amt) as pay_amt,
       now() as etl_tm
from(
    select f1.dt,f1.activity_id,f1.activity_name,f1.country_code,f1.app_language,f1.platform,f1.app_version,f1.first_subscription,
           f1.sku_id,f1.product_id,f1.product_name,
           row_number() over(partition by f1.order_no order by p1.dt,p1.order_no) rn,
           p1.dt as pay_dt,
           p1.user_id,
           p1.pay_amt
    from pay f1
    left join (
        select a1.dt,a1.order_no,a1.user_id,a1.product_id,b2.sku_id as sku_id,a1.real_dollar as pay_amt,a1.first_subscription_order_no,
               a1.first_subscription
        from dwd.dwd_trade_subscription_user_view a1
        left join dim.dim_sub_product_info_view b2 on a1.product_id=b2.product_id
        where dt<='${date_var}' and status in(1,2,5)
    ) p1 on f1.first_subscription_order_no=p1.first_subscription_order_no and f1.dt<=p1.dt and f1.sku_id=p1.sku_id
)t1
where rn>1
group by 1,2,3,4,5,6,7,8,9,10,11;