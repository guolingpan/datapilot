/**
create table ads.ads_bi_audiences_user_ltv(
    dt               date comment '统计日期,用户新增日期',
    md5_key          string comment 'md5_key',
    user_type        int comment '0是新用户，1是老用户',
   platform          int comment  '设备',
   country_code      string comment  '国家',
   monetization_id   bigint comment  '策略id',
   monetization_unt  bitmap comment  '命中用户数',
   l0                decimal(20,6) comment  '受众后当天充值金额',
   l1                decimal(20,6) comment  '受众后1天内充值金额',
   l2                decimal(20,6) comment  '受众后2天内充值金额',
   l3                decimal(20,6) comment  '受众后3天内充值金额',
   l5                decimal(20,6) comment  '受众后5天内充值金额',
   l7                decimal(20,6) comment  '受众后7天内充值金额',
   l15               decimal(20,6) comment  '受众后15天内充值金额',
   l30               decimal(20,6) comment  '受众后30天内充值金额',
   etl_tm             datetime comment '清洗时间'
) ENGINE = OLAP
primary KEY(dt,md5_key) comment '受众用户分群指标表'
PARTITION BY date_trunc('day', dt)
DISTRIBUTED BY HASH(md5_key) BUCKETS 3
PROPERTIES (
"replication_num" = "3",
"in_memory" = "false",
"storage_format" = "DEFAULT",
"enable_persistent_index" = "false"
);

 */

delete from ads.ads_bi_audiences_user_ltv where dt>=date_sub('${date_var}',interval 30 day) and dt<='${date_var}';
insert into ads.ads_bi_audiences_user_ltv
with pay as (
    select a1.dt,a1.user_id,sum(a1.pay_amt) as pay_amt
    from(
        select dt,user_id,pay_amt
        from dwm.dwm_trade_user_order_1d
        where dt>=date_sub('${date_var}',interval 30 day) and dt<='${date_var}' and order_status in(2,5) and
              dt>='2025-07-02'
        union all
        select dt,user_id,pay_amt
        from dwm.dwm_trade_user_subscribe_1d
        where dt>=date_sub('${date_var}',interval 30 day) and dt<='${date_var}' and status in(1,2,5)
              and dt>='2025-07-02'
        union all
        select dt,user_id,ecpm
        from dwm.dwm_ad_user_ad_revenue_1d
        where dt>=date_sub('${date_var}',interval 30 day) and dt<='${date_var}'
    )a1
    group by 1,2
),sc as (
    select a.dt,if(datediff(a.dt,acc.create_time)=0,0,1) as user_type,acc.platform,
           get_json_object(a.event_extra,'$.countryCode') as country_code,a.monetization_id,a.user_id
    from dwd.dwd_flow_app_audiences_event_view a
    left join dim.dim_user_account_view acc on a.user_id=acc.user_id
    where a.dt>=date_sub('${date_var}',interval 30 day) and a.dt<='${date_var}' and
          a.dt>='2025-07-02'
    group by 1,2,3,4,5,6
)
select sc.dt,
       md5(concat_ws('_',sc.user_type, sc.platform, sc.country_code, sc.monetization_id)) as md5_key,
       sc.user_type, sc.platform, sc.country_code, sc.monetization_id,
       bitmap_agg(sc.user_id) as unt,
       sum(if(datediff(pay.dt,sc.dt)<=0,pay.pay_amt,0)) as l0,
       sum(if(datediff(pay.dt,sc.dt)<=1,pay.pay_amt,0)) as l1,
       sum(if(datediff(pay.dt,sc.dt)<=2,pay.pay_amt,0)) as l2,
       sum(if(datediff(pay.dt,sc.dt)<=3,pay.pay_amt,0)) as l3,
       sum(if(datediff(pay.dt,sc.dt)<=5,pay.pay_amt,0)) as l5,
       sum(if(datediff(pay.dt,sc.dt)<=7,pay.pay_amt,0)) as l7,
       sum(if(datediff(pay.dt,sc.dt)<=15,pay.pay_amt,0)) as l15,
       sum(if(datediff(pay.dt,sc.dt)<=30,pay.pay_amt,0)) as l30,
       now() as etl_tm
from sc
left join pay on sc.user_id=pay.user_id and pay.dt>=sc.dt and sc.dt<=date_add(sc.dt,interval 30 day)
group by 1,2,3,4,5,6;