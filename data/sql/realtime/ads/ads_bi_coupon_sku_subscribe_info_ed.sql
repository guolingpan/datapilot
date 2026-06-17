insert overwrite ads.ads_bi_coupon_sku_subscribe_info_ed
with pay as (
    select a.dt,
           ifnull(a.coupon_id,'') as coupon_id,
           ifnull(d.coupon_name,'') as coupon_name,
           ifnull(a.country_code,'') as country_code,
           ifnull(a.app_language,'') as app_language,
           ifnull(a.platform,'') as platform,
           ifnull(app_version,'') as app_version,
           coalesce(a.sku_id,b.sku_id,'')  as sku_id,   -- 商品名称,先取业务表，取不到再去取配置表
           ifnull(b.subscription_id,'') as product_id,
           ifnull(b.name,'') as product_name,
           a.user_id,
           a.order_no,
           a.first_subscription,
           a.first_subscription_order_no,
           a.real_dollar  AS pay_amt
    from dwd.dwd_trade_subscription_user_view a
    left join dim.dim_sub_product_info_view b on a.product_id=b.product_id
    left join dim.dim_mg_coupon_view d ON a.coupon_id=d.id
    where dt<='${date_var}' and a.status IN (1,2,5) and a.coupon_id>0
)
select pay_dt as dt,
       md5(concat_ws('_',coupon_id,coupon_name,country_code,app_language,platform,app_version,sku_id,
           product_id,product_name)) as md5_key,
       coupon_id,coupon_name,country_code,app_language,platform,app_version,sku_id,product_id,product_name,
       bitmap_agg(user_id) as pay_unt,
       sum(pay_amt) as pay_amt,
       now() as etl_tm
from(
    select f1.dt,f1.coupon_id,f1.coupon_name,f1.country_code,f1.app_language,f1.platform,f1.app_version,f1.first_subscription,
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