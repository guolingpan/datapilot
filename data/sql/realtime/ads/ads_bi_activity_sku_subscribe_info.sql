/**
create table ads.ads_bi_activity_sku_subscribe_info(
    dt               date comment '统计日期',
    md5_key          string comment 'md5_key',
    activity_id      bigint comment '活动id',
    activity_name    string comment '活动名称',
    country_code     string comment '国家code',
    app_language     string comment '语言',
    platform         int    comment '设备',
    sku_id           string comment 'sku_id',
    product_id       string comment '产品_id',
    product_name     string comment '商品名称',
    sub_cnt          bigint comment '订阅次数，1首次订阅，2第一次续订,.......',
    pay_unt          bitmap comment '支付人数',
    pay_amt          decimal(20,6) comment '订阅金额',
    etl_tm           datetime comment '清洗时间'
) ENGINE = OLAP
primary KEY(dt,md5_key) comment '活动分商品订阅数据'
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(md5_key) BUCKETS 3
PROPERTIES (
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"enable_persistent_index" = "false"
);

 */
insert overwrite ads.ads_bi_activity_sku_subscribe_info
with pay as (
    select a1.dt,
           ifnull(a2.activity_id,'') as activity_id,
           ifnull(a2.activity_name,'') as activity_name,
           ifnull(a2.country_code,'') as country_code,
           ifnull(a2.app_language,'') as app_language,
           ifnull(a2.platform,'') as platform,
           ifnull(b2.sku_id,'') as sku_id,
           ifnull(b2.subscription_id,'') as product_id,
           ifnull(b2.name,'') as product_name,
           a1.user_id,
           a1.order_no,
           a1.first_subscription,
           a1.first_subscription_order_no,
           a1.pay_amt
    from(
        select dt,order_no,user_id,product_id,real_dollar as pay_amt,first_subscription_order_no,first_subscription
        from dwd.dwd_trade_subscription_user_view
        where dt<='${date_var}' and status in(1,2,5)
    )a1
    join(
        select dt,order_no,country_code,app_language,platform,sku_id,activity_id,activity_name
        from(
            select dt,order_no,country_code,app_language,platform,sku as sku_id,activity_id,activity_name,
                   row_number() over(partition by order_no order by lst_tm desc,order_no,country_code,app_language,platform,sku,activity_id,activity_name) rn
            from dwm.dwm_trade_user_pay_success_1d
            where dt<='${date_var}'
                  and activity_id is not null and cast(activity_id as string )!=''
                  and sku like '%sub%'
        )pay1
        where rn=1
    )a2 on a1.order_no =a2.order_no and datediff(a2.dt,a1.dt) in(-1,0,1)
    left join dim.dim_sub_product_info_view b2 on a1.product_id=b2.product_id
)
select dt,
       md5(concat_ws('_',activity_id,activity_name,country_code,app_language,platform,sku_id,product_id,product_name,rn)) as md5_key,
       activity_id,activity_name,country_code,app_language,platform,sku_id,product_id,product_name,rn as sub_cnt,
       bitmap_agg(user_id) as pay_unt,
       sum(pay_amt) as pay_amt,
       now() as etl_tm
from(
    select f1.dt,f1.activity_id,f1.activity_name,f1.country_code,f1.app_language,f1.platform,f1.sku_id,f1.product_id,f1.product_name,
           row_number() over(partition by f1.order_no order by p1.dt,p1.order_no) rn,
           p1.user_id,
           p1.pay_amt
    from pay f1
    left join (
        select dt,order_no,user_id,product_id,real_dollar as pay_amt,first_subscription_order_no,first_subscription
        from dwd.dwd_trade_subscription_user_view
        where dt<='${date_var}' and status in(1,2,5)
    ) p1 on f1.order_no=p1.first_subscription_order_no
    where f1.first_subscription=1
)t1
group by 1,2,3,4,5,6,7,8,9,10,11;